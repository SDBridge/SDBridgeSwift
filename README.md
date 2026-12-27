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

[YouTube video is here](https://www.youtube.com/channel/UCejg0KqpAvoEem4v5y1QbpA/videos).

[视频接入教程和常见问题都在这里（遇到问题一定要看哦😯 ）](https://search.bilibili.com/all?vt=57847329&keyword=SDBridgeSwift&from_source=webtop_search).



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

Usage
-----

```Swift
var bridge: WebViewJavascriptBridge!
```
1) Instantiate bridge with a WKWebView:
```Swift
func setupView() {
        title = "WebViewController"
        view.backgroundColor = .white
        view.addSubview(webView)
        bridge = WebViewJavascriptBridge(webView: webView, isHookConsole: true)
        
        // This can get javascript console.log / info / warn / error
        bridge.consolePipeClosure = { level, message in
            print("[\(level)] \(message)")
        }
        // This register for javascript call
        bridge.register(handlerName: "DeviceLoadJavascriptSuccess") { (parameters, callback) in
            let data = ["result":"iOS"]
            callback?(data)
        }
        let fileURL = URL.init(fileURLWithPath: Bundle.main.path(forResource: "Demo", ofType: "html")!)
        let request = URLRequest.init(url: fileURL, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 15.0)
        webView.navigationDelegate = self;
        // Loading html in local ，This way maybe meet cross domain. So You should not forget to set
        // webView.configuration.preferences.setValue(true, forKey: "allowFileAccessFromFileURLs")
        // If you loading remote web server,That can be ignored.
        webView.load(request)
        view.addSubview(callJavascriptBtn)
        view.addSubview(callJSAsyncBtn)
    }
```

2)  In Swift, and call a Javascript Sync function:

```Swift
  @objc func callSyncFunction(_ sender:UIButton){
    let data = ["iOSKey": "iOSValue"]
    bridge.call(handlerName: "GetToken", data: data) { responseData in
        guard let res = responseData else {
            print("Javascript console.log give native is nil!")
            return
        }
        print(res)
    }
    }
```
3) In Swift, and call a Javascript Async function:
```Swift
  @objc func callJSAsyncFunction(_ sender:UIButton){
        let data = ["iOSKey": "iOSValue"]
        bridge.call(handlerName: "AsyncCall", data: data) { responseData in
            guard let res = responseData else {
                print("Javascript console.log give native is nil!")
                return
            }
            print(res)
        }
    }
```
4) In javascript file or typescript and html file like :
	
```javascript
<script>
    console.log("1111111111111");
    const bridge = window.WebViewJavascriptBridge;
    // JS tries to call the native method to judge whether it has been loaded successfully and let itself know whether its user is in android app or IOS app
    bridge.callHandler('DeviceLoadJavascriptSuccess', {key: 'JSValue'}, function(response) {
        let result = response.result
        if (result === "iOS") {
        console.log("Javascript was loaded by IOS and successfully loaded.");
        window.iOSLoadJSSuccess = true;
        } else if (result === "Android") {
        console.log("Javascript was loaded by Android and successfully loaded.");
        window.AndroidLoadJSSuccess = true;
       }
    });
    // JS register method is called by native
    bridge.registerHandler('GetToken', function(data, responseCallback) {
        console.log(data);
        let result = {token: "I am javascript's token"}
        //JS gets the data and returns it to the native
        responseCallback(result)
    });
    
    bridge.registerHandler('AsyncCall', function(data, responseCallback) {
        console.log(data);
        //Call await function must with  (async () => {})();
        (async () => {
            const callback = await generatorLogNumber(1);
            let result = {token: callback};
            responseCallback(result);
        })();
    });

    function generatorLogNumber(n){
        return new Promise(res => {
            setTimeout(() => {
            res("Javascript async/await callback Ok");
              }, 1000);
        });
     }
</script>
```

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
