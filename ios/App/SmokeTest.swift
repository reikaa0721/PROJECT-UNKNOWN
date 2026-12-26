import Foundation
import WebKit

// Only the simulator executable includes this integration test.
@MainActor
func runSmokeTest(_ browser: WKWebView) {
    let script = #"""
        const delay = ms => new Promise(resolve => setTimeout(resolve, ms));
        async function until(predicate, name) {
            for (let n = 0; n < 400; n++) {
                if (predicate()) return;
                await delay(100);
            }
            throw Error("Timeout: " + name);
        }
        try {
            const title = () => document.querySelector("#title")?.textContent.replace(/\s/g, "");
            await until(() => title()?.includes("晴海列车"), "first station: " + title());
            const play = document.querySelector("#play");
            play.click();
            await until(() => play.getAttribute("aria-pressed") === "true", "play state");
            const elapsed = () => document.querySelector("#elapsed")?.textContent.trim() ?? "";
            await until(() => /^\d+:[0-5]\d$/.test(elapsed()) && /[1-9]/.test(elapsed()), "player clock");
            const played = elapsed();
            document.querySelector("#next").click();
            await until(() => title()?.includes("风之丘"), "next station");
            await until(() => /[1-9]/.test(elapsed()), "second clock");
            const slider = document.querySelector("#seek");
            slider.value = "20";
            for (const kind of ["input","change"]) slider.dispatchEvent(new Event(kind,{bubbles:true}));
            await until(() => /0:2/.test(elapsed()), "seek");
            document.querySelector("#list").click();
            await until(()=>document.querySelector("#panel").open,"station list");
            document.querySelector("#close").click();
            document.querySelector("#mixer").click();
            const value = document.querySelector("#v1");
            value.value = "35";
            value.dispatchEvent(new Event("input",{bubbles:true}));
            if (document.querySelector("#o1").textContent !== "35%") throw Error("mixer");
            document.querySelector("#reset").click();
            document.querySelector("#close").click();
            const audio = new Audio("music/1.mp3");
            audio.muted = true;
            await audio.play();
            await until(() => audio.currentTime > 0.3, "local MP3 decode");
            audio.pause();
            await delay(1200);
            return {ok:true, played, station:title(), duration:audio.duration, width:innerWidth, height:innerHeight};
        } catch (error) {
            return {ok:false, message:String(error)};
        }
        """#
    browser.callAsyncJavaScript(script, arguments: [:], in: nil, in: .page) { result in
        let report: Any
        switch result {
        case .success(let value): report = value
        case .failure(let error): report = ["ok": false, "message": String(describing: error)]
        }
        do {
            let data = try JSONSerialization.data(withJSONObject: report, options: [.prettyPrinted])
            let location = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            try data.write(to: location.appendingPathComponent("result.json"), options: .atomic)
        } catch {
            NSLog("Smoke test: %@", error.localizedDescription)
        }
    }
}
