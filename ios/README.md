# iPhone 安装与诊断

NAMI FM 支持 iOS 16.0 及以上版本。Release 用 Xcode 的 iphoneos SDK 构建，目标为 arm64，标识符 io.github.reikaa0721.namifm。应用只用系统框架，未申请推送、应用组或其他专用权限。音频与插画随包提供。

## 安装

1. 在电脑上下载新版本的 NamiFM.ipa。不要使用旧项目 1.0 包。使用 macOS 的 shasum -a 256 或 Windows PowerShell 的 Get-FileHash 对照发布页摘要。
2. IPA 不带开发者签名和描述文件。使用 [Sideloadly](https://sideloadly.io/) 连接受信任的 iPhone，拖入该文件，用自己的 Apple 账户完成签名安装。也可按照 [AltStore Classic](https://faq.altstore.io/altstore-classic/how-to-install-altstore) 的说明设置 AltServer，在 My Apps 下点加号导入 IPA。账户信息只在签名工具内输入。
3. 按 iOS 提示开启开发者模式，必要时在「设置 → 通用 → VPN 与设备管理」信任本人开发者身份。个人免费签名通常需要每七天刷新。更新时使用相同账户和相同签名工具设置，以尽量保留数据。
4. 首次进入应看见海边列车。播放数秒后换台，再回到主屏幕，重新打开并验证播放。开启飞行模式后再冷启动一次。

## 如果点击后立即退出

记录设备型号、iOS 版本、签名方式与时间。检查开发者模式、描述文件有效期以及设备是否信任签名。到「设置 → 隐私与安全性 → 分析与改进 → 分析数据」寻找对应时刻 NamiFM 或 JetsamEvent 的记录。诊断时只需异常类型、终止原因、缺失库名和崩溃线程，分享前移除个人标识。不要提交到公开仓库。

## 在 Mac 复现

安装完整 Xcode 和 iOS Simulator 运行时、Homebrew、Node.js 22。运行以下命令。

```sh
npm ci
npm run build
bash ios/ci.sh
```

脚本用 XcodeGen 生成工程。真机目标和模拟器测试目标分别编译。build/report 包含模拟器实拍、H.264 录屏、资源使用采样、启动和测试日志。build/NamiFM.ipa 仅取自 Release-iphoneos。失败时也可能留下中间文件，请以测试状态和正式发布页为准。
