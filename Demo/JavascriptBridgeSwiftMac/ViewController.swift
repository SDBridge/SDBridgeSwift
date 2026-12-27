import Cocoa
import WebKit

class ViewController: NSViewController {
    private var bridge: WebViewJavascriptBridge?

    private lazy var webView: WKWebView = {
        let webView = WKWebView(frame: .zero, configuration: WKWebViewConfiguration())
        webView.navigationDelegate = self
        webView.translatesAutoresizingMaskIntoConstraints = false
        return webView
    }()

    private lazy var callSyncButton: NSButton = {
        let button = NSButton(title: "callSyncBtn", target: self, action: #selector(callSyncFunction))
        button.bezelStyle = .rounded
        button.translatesAutoresizingMaskIntoConstraints = false
        return button
    }()

    private lazy var callAsyncButton: NSButton = {
        let button = NSButton(title: "callAsyncBtn", target: self, action: #selector(callAsyncFunction))
        button.bezelStyle = .rounded
        button.translatesAutoresizingMaskIntoConstraints = false
        return button
    }()

    override func loadView() {
        view = NSView(frame: NSRect(x: 0, y: 0, width: 960, height: 680))
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        setupView()
    }

    private func setupView() {
        view.addSubview(webView)
        view.addSubview(callSyncButton)
        view.addSubview(callAsyncButton)

        NSLayoutConstraint.activate([
            webView.topAnchor.constraint(equalTo: view.topAnchor),
            webView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            webView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            webView.bottomAnchor.constraint(equalTo: callSyncButton.topAnchor, constant: -16),

            callSyncButton.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            callSyncButton.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -16),
            callSyncButton.widthAnchor.constraint(equalToConstant: 140),

            callAsyncButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24),
            callAsyncButton.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -16),
            callAsyncButton.widthAnchor.constraint(equalToConstant: 140)
        ])

        #if DEBUG
        let hookConsole = true
        #else
        let hookConsole = false
        #endif
        let bridge = WebViewJavascriptBridge(webView: webView, isHookConsole: hookConsole)
        self.bridge = bridge

        bridge.consolePipeClosure = { level, message in
            print("[\(level)] \(message)")
        }
        bridge.register(handlerName: "DeviceLoadJavascriptSuccess") { _, callback in
            callback?(["result": "macOS"])
        }

        guard let fileURL = Bundle.main.url(forResource: "Demo", withExtension: "html") else {
            print("Demo.html not found")
            return
        }
        webView.loadFileURL(fileURL, allowingReadAccessTo: fileURL.deletingLastPathComponent())
    }

    @objc private func callSyncFunction() {
        let data = ["macKey00": "macValue00"]
        bridge?.call(handlerName: "GetToken", data: data) { [weak self] responseData in
            self?.printJSResponse(responseData)
        }
    }

    @objc private func callAsyncFunction() {
        let data = ["macKey01": "macValue01"]
        bridge?.call(handlerName: "AsyncCall", data: data) { [weak self] responseData in
            self?.printJSResponse(responseData)
        }
    }

    private func printJSResponse(_ responseData: Any?) {
        guard let res = responseData else {
            print("JS response is nil")
            return
        }
        print(res)
    }

    deinit {
        print("\(type(of: self)) release")
    }
}

extension ViewController: WKNavigationDelegate {
    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        print("didFail---->")
        print(error)
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        print("didFinish---->")
    }

    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
        print("didStartProvisionalNavigation---->")
    }
}
