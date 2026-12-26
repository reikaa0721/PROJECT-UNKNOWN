import UIKit
import AVFoundation
import WebKit

@main
final class AppDelegate: UIResponder, UIApplicationDelegate {
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions options: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, mode: .default)
        } catch {
            NSLog("Audio session: %@", error.localizedDescription)
        }
        return true
    }

    func application(_ application: UIApplication,
                     configurationForConnecting session: UISceneSession,
                     options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        let config = UISceneConfiguration(name: nil, sessionRole: session.role)
        config.delegateClass = SceneDelegate.self
        return config
    }
}

final class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?
    func scene(_ scene: UIScene, willConnectTo session: UISceneSession,
               options connectionOptions: UIScene.ConnectionOptions) {
        guard let scene = scene as? UIWindowScene else { return }
        let window = UIWindow(windowScene: scene)
        window.rootViewController = RadioController()
        self.window = window
        window.makeKeyAndVisible()
    }
}

final class RadioController: UIViewController, WKNavigationDelegate {
    private var browser: WKWebView!
    private let root = (Bundle.main.resourceURL ?? Bundle.main.bundleURL).appendingPathComponent("Web", isDirectory: true)
    override var preferredStatusBarStyle: UIStatusBarStyle { .lightContent }

    override func loadView() {
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        browser = WKWebView(frame: .zero, configuration: config)
        browser.navigationDelegate = self
        browser.scrollView.contentInsetAdjustmentBehavior = .never
        browser.scrollView.bounces = false
        browser.isOpaque = false
        browser.backgroundColor = UIColor(red: 0.03, green: 0.32, blue: 0.68, alpha: 1)
        #if targetEnvironment(simulator)
        if ProcessInfo.processInfo.arguments.contains("--ui-test") {
            // XCUITest drives physical coordinates. Keep its snapshots local
            // to UIKit; enumerating the remote WebContent tree can time out.
            let container = UIView(frame: UIScreen.main.bounds)
            browser.frame = container.bounds
            browser.autoresizingMask = [.flexibleWidth,.flexibleHeight]
            browser.accessibilityElementsHidden = true
            container.addSubview(browser)
            view = container
            return
        }
        #endif
        view = browser
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        openRadio()
    }

    private var terminations = 0
    private func openRadio() {
        let missing = ["index.html","app.js","style.css"].filter {
            !FileManager.default.isReadableFile(atPath:root.appendingPathComponent($0).path)
        }
        if !missing.isEmpty {
            let message = UILabel()
            message.text = "应用资源不完整，请重新安装完整的 IPA。"
            message.textColor = .white
            message.textAlignment = .center
            message.numberOfLines = 0
            message.frame = browser.bounds
            message.autoresizingMask = [.flexibleWidth,.flexibleHeight]
            browser.addSubview(message)
            return
        }
        browser.loadFileURL(root.appendingPathComponent("index.html"), allowingReadAccessTo: root)
    }

    func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
                 decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        guard let url = action.request.url, url.isFileURL,
              url.resolvingSymlinksInPath().path.hasPrefix(root.resolvingSymlinksInPath().path + "/") else {
            decisionHandler(.cancel)
            return
        }
        decisionHandler(.allow)
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        terminations += 1
        if terminations < 3 { openRadio() }
        else { retry(NSError(domain:"NamiFM",code:1)) }
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!,
                 withError error: Error) {
        retry(error)
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        retry(error)
    }

    private func retry(_ error: Error) {
        guard (error as NSError).code != NSURLErrorCancelled,
              presentedViewController == nil else { return }
        let alert = UIAlertController(title: "暂时无法打开电台", message: error.localizedDescription,
                                      preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "重试", style: .default) { [weak self] _ in
            self?.openRadio()
        })
        present(alert, animated: true)
    }

    #if targetEnvironment(simulator)
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        if ProcessInfo.processInfo.arguments.contains("--ui-test") {
            // Expose the actual DOM playback state to XCTest even when
            // WebKit's accessibility tree has not finished populating.
            let status = UILabel(frame:CGRect(x:4,y:55,width:116,height:20))
            status.font = .systemFont(ofSize:10)
            status.textColor = .white
            status.isAccessibilityElement = true
            view.addSubview(status)
            view.accessibilityElements = [status]
            _ = Timer.scheduledTimer(withTimeInterval:1,repeats:true) { [weak webView] timer in
                guard let webView else {timer.invalidate();return}
                webView.evaluateJavaScript("document.querySelector('#stations button') ? (document.querySelector('main').classList.contains('playing') ? 'RadioPlaying':'RadioReady') : ''") { value,_ in
                    status.text = value as? String
                    status.accessibilityIdentifier = status.text
                }
            }
            return
        }
        guard ProcessInfo.processInfo.arguments.contains("--verify-radio") else { return }
        runSmokeTest(webView)
    }
    #endif
}
