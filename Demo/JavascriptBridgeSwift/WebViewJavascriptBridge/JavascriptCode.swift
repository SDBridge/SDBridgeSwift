//
//  JavascriptCode.swift
//  JavascriptBridgeSwift
//
//  Created by HSK on 2022/5/13.
//

import Foundation
struct JavascriptCode {
    public static func bridge() ->String {
        let bridgeJS = """
            ;(function(window) {
               if (window.WebViewJavascriptBridge) {
                   return;
               }
               window.WebViewJavascriptBridge = {
                   registerHandler: registerHandler,
                   callHandler: callHandler,
                   handleMessageFromNative: handleMessageFromNative
               };
               let messageHandlers = {};
               let responseCallbacks = {};
               let uniqueId = 1;
               function registerHandler(handlerName, handler) {
                   messageHandlers[handlerName] = handler;
               }
               function callHandler(handlerName, data, responseCallback) {
                   if (arguments.length === 2 && typeof data == 'function') {
                       responseCallback = data;
                       data = null;
                   }
                   doSend({ handlerName:handlerName, data:data }, responseCallback);
               }
               function doSend(message, responseCallback) {
                   if (responseCallback) {
                       const callbackId = 'cb_'+(uniqueId++)+'_'+new Date().getTime();
                       responseCallbacks[callbackId] = responseCallback;
                       message['callbackId'] = callbackId;
                   }
                   window.webkit.messageHandlers.normal.postMessage(JSON.stringify(message));
               }
               function handleMessageFromNative(messageJSON) {
                   const message = JSON.parse(messageJSON);
                   let responseCallback;
                   if (message.responseId) {
                       responseCallback = responseCallbacks[message.responseId];
                       if (!responseCallback) {
                           return;
                       }
                       responseCallback(message.responseData);
                       delete responseCallbacks[message.responseId];
                   } else {
                       if (message.callbackId) {
                           const callbackResponseId = message.callbackId;
                           responseCallback = function(responseData) {
                               doSend({ handlerName:message.handlerName, responseId:callbackResponseId, responseData:responseData });
                           };
                       }
                       const handler = messageHandlers[message.handlerName];
                       if (!handler) {
                           console.log("WebViewJavascriptBridge: WARNING: no handler for message from ObjC:", message);
                       } else {
                           handler(message.data, responseCallback);
                       }
                   }
               }
           })(window);
        """
        return bridgeJS
    }
    
    public static func hookConsole() ->String {
        let hookConsole = """
           ;(function(window) {
              if(window.hookConsole){
                  console.log("hook Console have already finished.");
                  return ;
              }
              // 序列化对象为字符串，处理各种类型和循环引用
              let serializeObject = function (obj, visited) {
                  visited = visited || new WeakSet();
                  
                  // 基本类型处理
                  if (obj === null) {
                      return "null";
                  }
                  
                  if (obj === undefined) {
                      return "undefined";
                  }
                  
                  if (typeof obj === 'string') {
                      return obj;
                  }
                  
                  if (typeof obj === 'number' || typeof obj === 'boolean') {
                      return String(obj);
                  }
                  
                  // 防止循环引用
                  if (typeof obj === 'object' && visited.has(obj)) {
                      return "[Circular]";
                  }
                  
                  try {
                      // 处理特殊对象类型
                      if (obj instanceof Error) {
                          return "[Error: " + obj.message + (obj.stack ? "\\n" + obj.stack : "") + "]";
                      }
                      
                      if (obj instanceof Promise) {
                          return "[Promise]";
                      }
                      
                      if (obj instanceof Date) {
                          return "[Date: " + obj.toISOString() + "]";
                      }
                      
                      if (obj instanceof RegExp) {
                          return "[RegExp: " + obj.toString() + "]";
                      }
                      
                      if (typeof obj === 'function') {
                          return "[Function: " + (obj.name || 'anonymous') + "]";
                      }
                      
                      if (obj instanceof Array) {
                          if (typeof obj.length !== 'number' || obj.length === 0) {
                              return "[]";
                          }
                          visited.add(obj);
                          let items = [];
                          for (let i = 0; i < Math.min(obj.length, 100); i++) {
                              try {
                                  items.push(serializeObject(obj[i], visited));
                              } catch (e) {
                                  items.push("[Error serializing array item]");
                              }
                          }
                          if (obj.length > 100) {
                              items.push("... and " + (obj.length - 100) + " more items");
                          }
                          visited.delete(obj);
                          return "[" + items.join(", ") + "]";
                      }
                      
                      // 处理Set和Map（ES6+）
                      if (obj instanceof Set) {
                          let items = [];
                          let count = 0;
                          for (let item of obj) {
                              if (count++ >= 100) break;
                              items.push(serializeObject(item, visited));
                          }
                          if (obj.size > 100) {
                              items.push("... and " + (obj.size - 100) + " more items");
                          }
                          return "[Set: " + items.join(", ") + "]";
                      }
                      
                      if (obj instanceof Map) {
                          let items = [];
                          let count = 0;
                          for (let [key, value] of obj) {
                              if (count++ >= 100) break;
                              items.push(serializeObject(key, visited) + " => " + serializeObject(value, visited));
                          }
                          if (obj.size > 100) {
                              items.push("... and " + (obj.size - 100) + " more entries");
                          }
                          return "[Map: " + items.join(", ") + "]";
                      }
                      
                      // 处理DOM元素
                      if (obj && obj.nodeType !== undefined) {
                          return "[DOMElement: " + (obj.tagName || 'Unknown') + "]";
                      }
                      
                      // 普通对象处理
                      if (typeof obj === 'object') {
                          visited.add(obj);
                          let pairs = [];
                          let keyCount = 0;
                          
                          // 使用JSON.stringify作为主要方法，更可靠
                          // JSON.stringify会自动检测循环引用并抛出错误
                          try {
                              let jsonStr = JSON.stringify(obj, function(key, value) {
                                  // 转换特殊类型为字符串表示
                                  if (typeof value === 'function') {
                                      return "[Function: " + (value.name || 'anonymous') + "]";
                                  }
                                  if (value instanceof RegExp) {
                                      return value.toString();
                                  }
                                  if (value instanceof Date) {
                                      return value.toISOString();
                                  }
                                  if (value instanceof Error) {
                                      return value.toString();
                                  }
                                  // JSON.stringify会自动处理其他循环引用情况
                                  return value;
                              });
                              
                              if (jsonStr && jsonStr.length < 10000) {
                                  visited.delete(obj);
                                  return jsonStr;
                              }
                          } catch (e) {
                              // JSON.stringify失败（通常是循环引用或其他序列化错误），使用fallback方法
                              // 继续执行下面的手动序列化代码
                          }
                          
                          // Fallback: 手动序列化
                          for (let key in obj) {
                              if (keyCount++ >= 100) {
                                  pairs.push("... and more keys");
                                  break;
                              }
                              try {
                                  if (obj.hasOwnProperty(key)) {
                                      let value = obj[key];
                                      let keyStr = String(key);
                                      let valueStr = serializeObject(value, visited);
                                      pairs.push('"' + keyStr.replace(/"/g, '\\\\"') + '": ' + valueStr);
                                  }
                              } catch (e) {
                                  pairs.push('"' + key + '": [Error serializing value]');
                              }
                          }
                          
                          visited.delete(obj);
                          return "{" + pairs.join(", ") + "}";
                      }
                      
                      // 其他类型，尝试toString
                      return String(obj);
                      
                  } catch (e) {
                      return "[Error serializing object: " + e.message + "]";
                  }
              };
              
              // 保存原始的console.log方法
              const originalConsoleLog = window.console.log.bind(window.console);
              
              // 发送消息到原生代码的辅助函数
              let sendToNative = function (message) {
                  try {
                      if (window.webkit && window.webkit.messageHandlers && window.webkit.messageHandlers.console) {
                          window.webkit.messageHandlers.console.postMessage(message);
                      }
                  } catch (e) {
                      // 如果发送失败，静默处理，避免影响原有console.log功能
                      originalConsoleLog("[Bridge Error]: Failed to send message to native: " + e.message);
                  }
              };
              
              console.log("start hook Console.");
              
              // 重写console.log
              window.console.log = function() {
                  // 先调用原始的console.log，确保原有功能不受影响
                  originalConsoleLog.apply(window.console, arguments);
                  
                  // 尝试将每个参数序列化并发送到原生代码
                  for (let i = 0; i < arguments.length; i++) {
                      try {
                          const obj = arguments[i];
                          let serialized = serializeObject(obj);
                          
                          // 限制消息长度，避免过长消息导致问题
                          if (serialized.length > 50000) {
                              serialized = serialized.substring(0, 50000) + "... [truncated]";
                          }
                          
                          sendToNative(serialized);
                      } catch (e) {
                          // 如果序列化失败，发送错误信息
                          sendToNative("[Error serializing console.log argument: " + e.message + "]");
                      }
                  }
              };
              
              // 标记已经hook
              window.hookConsole = 1;
              
              console.log("end hook Console.");
          })(window);
        """
        return hookConsole
    }
}
