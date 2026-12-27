![](Resource/SDBridgeSwift.png)
![language](https://img.shields.io/badge/Language-Swift-green)
![language](https://img.shields.io/badge/support-Javascript/Async/Await-green)
[![Support](https://img.shields.io/badge/support-iOS%2015%2B%20-FB7DEC.svg?style=flat)](https://www.apple.com/nl/ios/)&nbsp;
[![Support](https://img.shields.io/badge/support-macOS%2010.15%2B-FB7DEC.svg?style=flat)](https://www.apple.com/macos/)&nbsp;
[![SPM](https://img.shields.io/badge/SPM-v1.1.2-green)](https://github.com/SDBridge/SDBridgeSwift)
[![Swift Package Manager](https://img.shields.io/badge/support-SwiftPackageManager-green)](https://www.swift.org/getting-started/#using-the-package-manager)

[SDBridgeOC](https://github.com/SDBridge/SDBridgeOC) is [here](https://github.com/SDBridge/SDBridgeOC).

If your h5 partner confused about how to deal with iOS and Android.
[This Demo maybe help](https://github.com/SDBridge/TypeScriptDemo).

### Swift Package Manager
The Swift Package Manager is a tool for automating the distribution of Swift code and is integrated into the swift compiler.

Once you have your Swift package set up, adding SDBridgeSwift as a dependency is as easy as adding it to the dependencies value of your Package.swift.
```swift
dependencies: [
    .package(url: "https://github.com/SDBridge/SDBridgeSwift", .upToNextMajor(from: "1.1.2"))
]
```

In Xcode, you can also add the package with **File → Add Package Dependencies…** and use:

```text
https://github.com/SDBridge/SDBridgeSwift
```

### Manual installation
Drag the `WebViewJavascriptBridge` folder into your project.

In the dialog that appears, uncheck "Copy items into destination group's folder" and select "Create groups for any folders".

## Usage

Keep a strong reference to the bridge, and create it **before** loading the page.

```swift
import WebKit
import SDBridgeSwift

final class WebViewController: UIViewController {
    private var bridge: WebViewJavascriptBridge?
    private let webView = WKWebView(frame: .zero, configuration: WKWebViewConfiguration())

    override func viewDidLoad() {
        super.viewDidLoad()
        setupBridge()
        loadDemoPage()
    }

    private func setupBridge() {
        #if DEBUG
        let hookConsole = true
        #else
        let hookConsole = false
        #endif

        let bridge = WebViewJavascriptBridge(webView: webView, isHookConsole: hookConsole)
        self.bridge = bridge

        // Native receives JS console.log / info / warn / error.
        // `level` is "log", "info", "warn" or "error".
        bridge.consolePipeClosure = { level, message in
            print("[\(level)] \(message)")
        }

        // JS calls this handler through bridge.callHandler(...)
        bridge.register(handlerName: "DeviceLoadJavascriptSuccess") { _, callback in
            callback?(["result": "iOS"]) // use "macOS" in a Mac app
        }
    }

    private func loadDemoPage() {
        guard let fileURL = Bundle.main.url(forResource: "Demo", withExtension: "html") else {
            return
        }
        webView.loadFileURL(fileURL, allowingReadAccessTo: fileURL.deletingLastPathComponent())
    }
}
```

If you integrate the source files manually, skip `import SDBridgeSwift`.

### Native calls JavaScript

`call(handlerName:data:callback:)` works for both sync and async JS handlers. The callback is invoked when JS calls `responseCallback`.

```swift
bridge?.call(handlerName: "GetToken", data: ["iOSKey": "iOSValue"]) { responseData in
    guard let responseData else {
        print("JS response is nil")
        return
    }
    print(responseData)
}

bridge?.call(handlerName: "AsyncCall", data: ["iOSKey": "iOSValue"]) { responseData in
    print(responseData ?? "JS response is nil")
}
```

### JavaScript

The bridge script is injected automatically. Use `window.WebViewJavascriptBridge` after the page starts.

```javascript
const bridge = window.WebViewJavascriptBridge;

bridge.callHandler("DeviceLoadJavascriptSuccess", { key: "JSValue" }, function (response) {
    if (response.result === "iOS") {
        console.log("Javascript was loaded by iOS.");
    } else if (response.result === "macOS") {
        console.log("Javascript was loaded by macOS.");
    }
});

bridge.registerHandler("GetToken", function (data, responseCallback) {
    console.log(data);
    responseCallback({ token: "I am javascript's token" });
});

bridge.registerHandler("AsyncCall", function (data, responseCallback) {
    console.log(data);
    (async () => {
        const result = await Promise.resolve("Javascript async/await callback Ok");
        responseCallback({ token: result });
    })();
});
```

### Notes

- `isHookConsole` defaults to `true`. Set it to `false` if you do not need JS logs on native.
- `injectionTime` defaults to `.atDocumentStart`.
- Create the bridge before `load` / `loadFileURL`, otherwise the injected scripts will miss the current page.
- For local HTML, prefer `loadFileURL(_:allowingReadAccessTo:)`.
- Call `bridge.reset()` when you need to clear registered handlers and pending callbacks, for example before loading a new page that should start clean.

# History version update ?
[v1.1.2](https://github.com/SDBridge/SDBridgeSwift/releases/tag/1.1.2)

1. Support macOS 10.15+.
2. Minimum iOS version is 15.
3. Hook `console.log` / `info` / `warn` / `error`, and pass `level` with each log.
4. One `console.xxx(...)` call sends one native message.
5. `consolePipeClosure` is now `(_ level: String, _ message: String) -> Void`.
6. When `isHookConsole` is `false`, the console script and handler are not registered.
7. Console hook is injected into all frames. Bridge script stays main-frame only.

[v1.0.4](https://github.com/SDBridge/SDBridgeSwift)

1.Swift can get console.log [Multi parameter](https://github.com/SDBridge/SDBridgeSwift/blob/main/WebViewJavascriptBridge/JavascriptCode.swift#L74).

[v1.0.5](https://github.com/SDBridge/SDBridgeSwift)

1.Optimize code.

## License

SDBridgeSwift is released under the MIT license. [See LICENSE](https://github.com/SDBridge/SDBridgeSwift/blob/main/LICENSE) for details.
