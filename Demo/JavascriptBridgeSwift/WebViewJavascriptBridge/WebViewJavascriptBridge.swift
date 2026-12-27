//  Permission is hereby granted, free of charge, to any person obtaining a copy
//  of this software and associated documentation files (the "Software"), to deal
//  in the Software without restriction, including without limitation the rights
//  to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
//  copies of the Software, and to permit persons to whom the Software is
//  furnished to do so, subject to the following conditions:
//
//  The above copyright notice and this permission notice shall be included in
//  all copies or substantial portions of the Software.
//
//  THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
//  IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
//  FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
//  AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
//  LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
//  OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN
//  THE SOFTWARE.

import Foundation
import WebKit
enum PipeType: String {
    case normal
    case console
}

public typealias ConsolePipeClosure = (_ level: String, _ message: String) -> Void

public class WebViewJavascriptBridge: NSObject {
    private weak var webView: WKWebView?
    private var base: WebViewJavascriptBridgeBase!
    private var isHookConsole: Bool
    public var consolePipeClosure: ConsolePipeClosure?
    public init(webView: WKWebView,isHookConsole: Bool = true, injectionTime: WKUserScriptInjectionTime = .atDocumentStart) {
        self.isHookConsole = isHookConsole
        super.init()
        self.webView = webView
        base = WebViewJavascriptBridgeBase()
        base.delegate = self
        addScriptMessageHandlers()
        injectJavascriptFile(isHookConsole: isHookConsole,injectionTime: injectionTime)
    }

    deinit {
        print("\(type(of: self)) release")
        removeScriptMessageHandlers()
    }

    // MARK: - Public Funcs

    public func reset() {
        base.reset()
    }

    public func register(handlerName: String, handler: @escaping WebViewJavascriptBridgeBase.Handler) {
        base.messageHandlers[handlerName] = handler
    }

    public func remove(handlerName: String) -> WebViewJavascriptBridgeBase.Handler? {
        return base.messageHandlers.removeValue(forKey: handlerName)
    }

    public func call(handlerName: String, data: Any? = nil, callback: WebViewJavascriptBridgeBase.Callback? = nil) {
        base.send(handlerName: handlerName, data: data, callback: callback)
    }

    private func injectJavascriptFile(isHookConsole: Bool ,injectionTime: WKUserScriptInjectionTime ) {
        let bridgeScript = WKUserScript(source: JavascriptCode.bridge(), injectionTime: injectionTime, forMainFrameOnly: true)
        webView?.configuration.userContentController.addUserScript(bridgeScript)
        if isHookConsole {
            let hookConsoleScript = WKUserScript(source: JavascriptCode.hookConsole(), injectionTime: injectionTime, forMainFrameOnly: false)
            webView?.configuration.userContentController.addUserScript(hookConsoleScript)
        }
    }

    private func addScriptMessageHandlers() {
        webView?.configuration.userContentController.add(LeakAvoider(delegate: self), name: PipeType.normal.rawValue)
        if isHookConsole {
            webView?.configuration.userContentController.add(LeakAvoider(delegate: self), name: PipeType.console.rawValue)
        }
    }

    private func removeScriptMessageHandlers() {
        webView?.configuration.userContentController.removeScriptMessageHandler(forName: PipeType.normal.rawValue)
        if isHookConsole {
            webView?.configuration.userContentController.removeScriptMessageHandler(forName: PipeType.console.rawValue)
        }
    }
}

extension WebViewJavascriptBridge: WebViewJavascriptBridgeBaseDelegate {
    func evaluateJavascript(javascript: String, completion: CompletionHandler) {
        guard let webView = webView else {
            completion?(nil, NSError(domain: "WebViewJavascriptBridge", code: -1, userInfo: [NSLocalizedDescriptionKey: "WKWebView is nil"]))
            return
        }
        webView.evaluateJavaScript(javascript, completionHandler: completion)
    }
}

extension WebViewJavascriptBridge: WKScriptMessageHandler {
    public func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        if message.name == PipeType.console.rawValue {
            guard let payload = message.body as? [String: Any],
                  let level = payload["level"] as? String,
                  let logMessage = payload["message"] as? String else {
                return
            }
            consolePipeClosure?(level, logMessage)
        } else if message.name == PipeType.normal.rawValue {
            let body = message.body as? String
            guard let resultStr = body else { return }
            base.flush(messageQueueString: resultStr)
        }
    }
}

class LeakAvoider: NSObject {
    weak var delegate: WKScriptMessageHandler?
    init(delegate: WKScriptMessageHandler) {
        super.init()
        self.delegate = delegate
    }
}

extension LeakAvoider: WKScriptMessageHandler {
    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        delegate?.userContentController(userContentController, didReceive: message)
    }
}
