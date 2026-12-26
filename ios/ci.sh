#!/bin/bash
set -euo pipefail
mkdir -p build/report
xc=(xcodebuild -project ios/NamiFM.xcodeproj -scheme NamiFM -derivedDataPath build/dd)
if [[ $# == 0 ]]; then
  for step in prepare release simulator first second; do bash "$0" "$step"; done
  exit
fi
case "$1" in
prepare)
xcodebuild -version
uname -m
xcrun simctl list devices available
curl -fLsS --retry 3 https://github.com/yonaskolb/XcodeGen/releases/download/2.49.1/xcodegen.zip -o build/xcodegen.zip
echo '85a9fc411a8d0c1679093b9cd56f6cc4d6b360758eb8a0819cc730e10730f63b  build/xcodegen.zip' | shasum -a 256 -c -
unzip -qo build/xcodegen.zip -d build/generator
gen=$(find "$PWD/build/generator" -type f -name xcodegen | head -1)
chmod +x "$gen"
mkdir -p ios/Web; cp -R dist/. ios/Web/
icons=ios/App/Assets.xcassets/AppIcon.appiconset
mkdir -p "$icons"
cp ios/icon.png "$icons/icon.png"
echo '{"info":{"author":"xcode","version":1}}' >ios/App/Assets.xcassets/Contents.json
echo '{"images":[{"filename":"icon.png","idiom":"universal","platform":"ios","size":"1024x1024"}],"info":{"author":"xcode","version":1}}' >"$icons/Contents.json"
(cd ios && "$gen" generate)

;;
release)
"${xc[@]}" -configuration Release -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO ARCHS=arm64 build >build/device.log || { tail -100 build/device.log; exit 1; }
mkdir -p build/Payload
cp -R build/dd/Build/Products/Release-iphoneos/NamiFM.app build/Payload/
app=build/Payload/NamiFM.app
xcrun lipo "$app/NamiFM" -verify_arch arm64
xcrun vtool -show-build "$app/NamiFM" | tee build/report/device.txt
grep -Eq 'platform +IOS$' build/report/device.txt
otool -L "$app/NamiFM" | tee -a build/report/device.txt
plutil -p "$app/Info.plist" | tee -a build/report/device.txt
test -s "$app/Web/index.html"
test ! -e "$app/embedded.mobileprovision"
if codesign -d "$app" 2>/dev/null; then codesign --remove-signature "$app"; fi
test "$(plutil -extract CFBundleSupportedPlatforms.0 raw "$app/Info.plist")" = iPhoneOS
test "$(plutil -extract CFBundleIdentifier raw "$app/Info.plist")" = io.github.reikaa0721.namifm
(cd build && ditto -c -k --keepParent Payload NamiFM.ipa && unzip -tq NamiFM.ipa)
;;
simulator)
xcrun simctl list devices available -j | python3 -c '
import sys,json
for rt,ds in sorted(json.load(sys.stdin)["devices"].items(),reverse=True):
 phones=[d for d in ds if d["name"].startswith("iPhone")]
 if len(phones)>1:
  print(next((d for d in phones if "Max" not in d["name"] and "Plus" not in d["name"]),phones[0])["udid"])
  print(next((d for d in phones if "Max" in d["name"]),phones[-1])["udid"])
  break' >build/ids
id=$(head -1 build/ids)
xcrun simctl boot "$id" || true
"${xc[@]}" -destination "id=$id" build-for-testing >build/sim.log || { tail -100 build/sim.log; exit 1; }
;;
first|second)
bid=io.github.reikaa0721.namifm
collect(){
  if [[ -n "${pid:-}" ]];then kill -INT "$pid" || true; for count in {1..10};do kill -0 "$pid" 2>/dev/null || break; sleep 1;done; kill -TERM "$pid" 2>/dev/null || true; wait "$pid" || true; unset pid; fi
  xcrun simctl spawn "$id" log show --last 8m --predicate 'process == "NamiFM"' >"build/report/$id.log" || true
  find ~/Library/Logs/DiagnosticReports -name 'NamiFM*' -exec cp {} build/report/ \; || true
}
trap collect EXIT
if [[ "$1" == first ]];then id=$(head -1 build/ids);else id=$(tail -1 build/ids);fi
  xcrun simctl bootstatus "$id" -b
  xcrun simctl install "$id" build/dd/Build/Products/Debug-iphonesimulator/NamiFM.app
  dir=$(xcrun simctl get_app_container "$id" "$bid" data)
  xcrun simctl io "$id" recordVideo --codec=h264 "build/report/$id.mp4" &
  pid=$!
  start=$(date +%s)
  time xcrun simctl launch "$id" "$bid" --verify-radio
  sleep 2
  ps -A -o rss=,pcpu=,comm= | grep '/NamiFM.app/NamiFM' >"build/report/$id-usage.txt" || true
  xcrun simctl io "$id" screenshot "build/report/$id.png"
  for i in {1..240};do [[ -s "$dir/Documents/result.json" ]] && break; sleep 1;done
  echo "Smoke test wall seconds: $(($(date +%s)-start))" >>"build/report/$id-usage.txt"
  cp "$dir/Documents/result.json" "build/report/$id.json"
  cat "build/report/$id.json"
  python3 -c 'import sys,json;assert json.load(open(sys.argv[1]))["ok"]' "build/report/$id.json"
  xcrun simctl io "$id" screenshot "build/report/played-$id.png"
  xcrun simctl terminate "$id" "$bid"
  collect
  if [[ "$1" == second ]]; then
  "${xc[@]}" -destination "id=$id" -parallel-testing-enabled NO test-without-building | tee "build/report/test-$id.log"
  fi
  xcrun simctl shutdown "$id"
trap - EXIT
;;
esac
