//
//  WebViewController.swift
//  JavascriptBridgeSwift
//
//  Created by 1 on 2022/3/22.
//

import UIKit
import WebKit
let KScreenWidth = UIScreen.main.bounds.size.width
let KScreenHeight = UIScreen.main.bounds.size.height
class WebViewController: UIViewController {
    private var bridge: WebViewJavascriptBridge?
    lazy var webView: WKWebView = {
        let webView = WKWebView.init(frame: CGRect(x: 0, y: 0, width: KScreenWidth, height: KScreenHeight ), configuration: WKWebViewConfiguration())
        webView.navigationDelegate = self
        webView.backgroundColor = .white
        webView.isOpaque = false
        return webView
    }()
    lazy var callJavascriptBtn: UIButton = {
        let button = UIButton(type: .custom)
        button.frame = CGRect(x: 40, y: KScreenHeight - 100, width: 150, height: 40)
        button.setTitle("callSyncBtn" , for: .normal)
        button.addTarget(self, action: #selector(callSyncFunction), for: .touchUpInside)
        button.layer.masksToBounds = true
        button.layer.cornerRadius = 6
        button.backgroundColor = .brown
        return button
    }()
    
    lazy var callJSAsyncBtn: UIButton = {
        let button = UIButton(type: .custom)
        button.frame = CGRect(x: KScreenWidth - 200, y: KScreenHeight - 100, width: 150, height: 40)
        button.setTitle("callAsyncBtn" , for: .normal)
        button.addTarget(self, action: #selector(callJSAsyncFunction), for: .touchUpInside)
        button.layer.masksToBounds = true
        button.layer.cornerRadius = 6
        button.backgroundColor = .brown
        return button
    }()
    override func viewDidLoad() {
        super.viewDidLoad()
        setupView()
    }
    func setupView() {
        title = "WebViewController"
        view.backgroundColor = .white
        view.addSubview(webView)
        #if DEBUG
        let hookConsole = true
        #else
        let hookConsole = false
        #endif
        let bridge = WebViewJavascriptBridge(webView: webView, isHookConsole: hookConsole)
        self.bridge = bridge
        
        // This can get javascript console.log / info / warn / error
        bridge.consolePipeClosure = { level, message in
            print("[\(level)] \(message)")
        }
        // This register for javascript call
        bridge.register(handlerName: "DeviceLoadJavascriptSuccess") { (parameters, callback) in
            let data = ["result":"iOS"]
            callback?(data)
        }
        
        guard let fileURL = Bundle.main.url(forResource: "Demo", withExtension: "html") else {
            print("Demo.html not found")
            return
        }
        webView.loadFileURL(fileURL, allowingReadAccessTo: fileURL.deletingLastPathComponent())
        view.addSubview(callJavascriptBtn)
        view.addSubview(callJSAsyncBtn)
    }
    @objc func callSyncFunction(_ sender:UIButton){
        let data = ["iOSKey00": "iOSValue00"]
        bridge?.call(handlerName: "GetToken", data: data) { [weak self] responseData in
            self?.printJSResponse(responseData)
        }
    }
    @objc func callJSAsyncFunction(_ sender:UIButton){
        let data = ["iOSKey01": "iOSValue01"]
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
extension WebViewController: WKNavigationDelegate {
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
