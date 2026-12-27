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
//
import Foundation
protocol WebViewJavascriptBridgeBaseDelegate: AnyObject {
    typealias CompletionHandler = ((Any?, Error?) -> Void)?
    func evaluateJavascript(javascript: String, completion: CompletionHandler)
}

extension WebViewJavascriptBridgeBaseDelegate {
    func evaluateJavascript(javascript: String) {
        evaluateJavascript(javascript: javascript, completion: nil)
    }
}

public class WebViewJavascriptBridgeBase: NSObject {
    public typealias Callback = (_ responseData: Any?) -> Void
    public typealias Handler = (_ parameters: [String: Any]?, _ callback: Callback?) -> Void
    public typealias Message = [String: Any]
    weak var delegate: WebViewJavascriptBridgeBaseDelegate?
    var responseCallbacks = [String: Callback]()
    var messageHandlers = [String: Handler]()
    var uniqueId = 0
    func reset() {
        performOnMainSync {
            self.responseCallbacks = [String: Callback]()
            self.uniqueId = 0
        }
    }

    func register(handlerName: String, handler: @escaping Handler) {
        performOnMainSync {
            self.messageHandlers[handlerName] = handler
        }
    }

    func remove(handlerName: String) -> Handler? {
        var removed: Handler?
        performOnMainSync {
            removed = self.messageHandlers.removeValue(forKey: handlerName)
        }
        return removed
    }

    func send(handlerName: String, data: Any?, callback: Callback?) {
        performOnMainSync {
            var message = [String: Any]()
            message["handlerName"] = handlerName
            if data != nil {
                message["data"] = data
            }
            var callbackID: String?
            if callback != nil {
                self.uniqueId += 1
                let id = "objc_cb_\(self.uniqueId)"
                callbackID = id
                self.responseCallbacks[id] = callback
                message["callbackId"] = id
            }
            if !self.dispatch(message: message), let callbackID = callbackID {
                let failedCallback = self.responseCallbacks.removeValue(forKey: callbackID)
                failedCallback?(nil)
            }
        }
    }

    func flush(messageQueueString: String) {
        performOnMainSync {
            guard let message = self.deserialize(messageJSON: messageQueueString) else {
                return
            }
            if let responseID = message["responseId"] as? String {
                guard let callback = self.responseCallbacks[responseID] else { return }
                callback(message["responseData"])
                self.responseCallbacks.removeValue(forKey: responseID)
            } else {
                var callback: Callback?
                if let callbackID = message["callbackId"] as? String {
                    callback = { [weak self] (_ responseData: Any?) in
                        let msg = ["responseId": callbackID, "responseData": responseData ?? NSNull()] as Message
                        self?.dispatch(message: msg)
                    }
                }
                guard let handlerName = message["handlerName"] as? String else { return }
                guard let handler = self.messageHandlers[handlerName] else {
                    print("NoHandlerException, No handler for message from JS: \(message)")
                    callback?(NSNull())
                    return
                }
                if let data = message["data"], !(data is [String: Any]) {
                    print("Invalid handler data type for \(handlerName): \(type(of: data))")
                }
                handler(message["data"] as? [String: Any], callback)
            }
        }
    }

    @discardableResult
    private func dispatch(message: Message) -> Bool {
        guard let messageJSON = serialize(message: message, pretty: false),
              let messageLiteral = javaScriptStringLiteral(messageJSON) else {
            return false
        }

        let javascriptCommand = "WebViewJavascriptBridge.handleMessageFromNative(\(messageLiteral));"
        let callbackID = message["callbackId"] as? String
        let completion: WebViewJavascriptBridgeBaseDelegate.CompletionHandler = { [weak self] _, error in
            guard let error = error else { return }
            print("evaluateJavaScript failed: \(error)")
            if let callbackID = callbackID {
                let failedCallback = self?.responseCallbacks.removeValue(forKey: callbackID)
                failedCallback?(nil)
            }
        }
        if Thread.current.isMainThread {
            delegate?.evaluateJavascript(javascript: javascriptCommand, completion: completion)
        } else {
            DispatchQueue.main.async { [weak self] in
                self?.delegate?.evaluateJavascript(javascript: javascriptCommand, completion: completion)
            }
        }
        return true
    }

    private func performOnMainSync(_ work: () -> Void) {
        if Thread.current.isMainThread {
            work()
        } else {
            DispatchQueue.main.sync(execute: work)
        }
    }

    // MARK: - JSON

    private func serialize(message: Message, pretty: Bool) -> String? {
        var result: String?
        do {
            let data = try JSONSerialization.data(withJSONObject: message, options: pretty ? .prettyPrinted : JSONSerialization.WritingOptions(rawValue: 0))
            result = String(data: data, encoding: .utf8)
        } catch {
            print(error)
        }
        return result
    }

    private func javaScriptStringLiteral(_ string: String) -> String? {
        guard let data = try? JSONSerialization.data(withJSONObject: [string], options: []),
              let encodedArray = String(data: data, encoding: .utf8),
              encodedArray.count >= 2 else {
            return nil
        }
        var literal = String(encodedArray.dropFirst().dropLast())
        literal = literal.replacingOccurrences(of: "\u{2028}", with: "\\u2028")
        literal = literal.replacingOccurrences(of: "\u{2029}", with: "\\u2029")
        return literal
    }

    private func deserialize(messageJSON: String) -> Message? {
        guard let data = messageJSON.data(using: .utf8) else { return nil }
        do {
            return try JSONSerialization.jsonObject(with: data, options: .allowFragments) as? Message
        } catch {
            print(error)
            return nil
        }
    }
}
