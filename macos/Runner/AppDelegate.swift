import Cocoa
import FlutterMacOS
import NetFS

@main
class AppDelegate: FlutterAppDelegate {
  private var activeSecurityScopedUrls: [String: URL] = [:]

  /// Purpose: Keep the macOS app alive after the last window closes.
  /// Inputs: `sender` when AppKit asks about shutdown behavior.
  /// Returns: `false`.
  /// Side effects: None.
  /// Notes: Supports tray-style behavior instead of quitting immediately.
  override func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
    return false
  }

  /// Purpose: Opt into secure state restoration support for the app.
  /// Inputs: `app` when AppKit checks restoration support.
  /// Returns: `true`.
  /// Side effects: None.
  /// Notes: Keep this enabled unless macOS restoration requirements change.
  override func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool {
    return true
  }

  /// Purpose: Register the dock-visibility bridge after the Flutter engine starts.
  /// Inputs: `notification` from the macOS launch lifecycle.
  /// Returns: None.
  /// Side effects: Installs a Flutter method-channel handler and may change dock activation policy later.
  /// Notes: The handler only supports dock visibility requests for the desktop tray workflow.
  override func applicationDidFinishLaunching(_ notification: Notification) {
    let controller = mainFlutterWindow?.contentViewController as? FlutterViewController
    if let messenger = controller?.engine.binaryMessenger {
      FlutterMethodChannel(name: "com.yuanzhe.my_anime/dock", binaryMessenger: messenger)
        .setMethodCallHandler { (_ call: FlutterMethodCall, result: @escaping FlutterResult) in
          switch call.method {
          case "setDockIconVisible":
            if let args = call.arguments as? [String: Any],
               let visible = args["visible"] as? Bool {
              NSApp.setActivationPolicy(visible ? .regular : .accessory)
              if visible {
                NSApp.activate(ignoringOtherApps: true)
              }
            }
            result(nil)
          default:
            result(FlutterMethodNotImplemented)
          }
        }

      FlutterMethodChannel(name: "com.yuanzhe.my_anime/downloads_macos", binaryMessenger: messenger)
        .setMethodCallHandler { [weak self] (_ call: FlutterMethodCall, result: @escaping FlutterResult) in
          guard let self = self else {
            result(nil)
            return
          }
          switch call.method {
          case "pickDirectoryWithBookmark":
            let panel = NSOpenPanel()
            panel.canChooseFiles = false
            panel.canChooseDirectories = true
            panel.allowsMultipleSelection = false
            panel.canCreateDirectories = true
            let response = panel.runModal()
            guard response == .OK, let url = panel.url else {
              result(nil)
              return
            }
            do {
              let data = try url.bookmarkData(
                options: [.withSecurityScope],
                includingResourceValuesForKeys: nil,
                relativeTo: nil
              )
              _ = url.startAccessingSecurityScopedResource()
              self.activeSecurityScopedUrls[url.path] = url
              result([
                "path": url.path,
                "bookmark": data.base64EncodedString(),
              ])
            } catch {
              result(FlutterError(code: "BOOKMARK_ERROR", message: error.localizedDescription, details: nil))
            }
          case "restoreBookmark":
            guard let args = call.arguments as? [String: Any],
                  let encoded = args["bookmark"] as? String,
                  let data = Data(base64Encoded: encoded) else {
              result(nil)
              return
            }
            do {
              var isStale = false
              let url = try URL(
                resolvingBookmarkData: data,
                options: [.withSecurityScope],
                relativeTo: nil,
                bookmarkDataIsStale: &isStale
              )
              let ok = url.startAccessingSecurityScopedResource()
              if ok {
                self.activeSecurityScopedUrls[url.path] = url
              }
              var refreshed: String? = nil
              if ok && isStale {
                if let newData = try? url.bookmarkData(
                  options: [.withSecurityScope],
                  includingResourceValuesForKeys: nil,
                  relativeTo: nil
                ) {
                  refreshed = newData.base64EncodedString()
                }
              }
              result([
                "path": url.path,
                "granted": ok,
                "refreshedBookmark": refreshed as Any,
              ])
            } catch {
              result(nil)
            }
          case "revealInFinder":
            if let args = call.arguments as? [String: Any],
               let path = args["path"] as? String {
              let url = URL(fileURLWithPath: path)
              NSWorkspace.shared.activateFileViewerSelecting([url])
            }
            result(nil)
          case "mountSmbShare":
            guard let args = call.arguments as? [String: Any],
                  let host = args["host"] as? String,
                  let share = args["share"] as? String else {
              result(FlutterError(code: "INVALID_ARGS", message: "Missing host or share", details: nil))
              return
            }
            let port = (args["port"] as? Int) ?? 445
            let username = args["username"] as? String
            let password = args["password"] as? String
            var comps = URLComponents()
            comps.scheme = "smb"
            comps.host = host
            if port != 445 {
              comps.port = port
            }
            comps.path = "/\(share)"
            guard let shareUrl = comps.url else {
              result(FlutterError(code: "INVALID_URL", message: "Invalid SMB URL", details: nil))
              return
            }
            DispatchQueue.global(qos: .userInitiated).async {
              var mountPoints: Unmanaged<CFArray>?
              let openOpts = NSMutableDictionary()
              let mountOpts = NSMutableDictionary()
              let status = NetFSMountURLSync(
                shareUrl as CFURL,
                nil,
                username as CFString?,
                password as CFString?,
                openOpts,
                mountOpts,
                &mountPoints
              )
              DispatchQueue.main.async {
                if status == 0,
                   let arr = mountPoints?.takeRetainedValue() as? [String],
                   let first = arr.first {
                  result(first)
                } else {
                  result(FlutterError(code: "SMB_MOUNT_FAILED", message: "NetFS mount failed (\(status))", details: nil))
                }
              }
            }
          default:
            result(FlutterMethodNotImplemented)
          }
        }
    }
  }

  /// Purpose: Release any active macOS security-scoped folder bookmarks on exit.
  /// Inputs: `notification`.
  /// Returns: None.
  /// Side effects: Calls `stopAccessingSecurityScopedResource` for every tracked folder URL.
  /// Notes: Keeps AppKit sandbox resource accounting balanced.
  override func applicationWillTerminate(_ notification: Notification) {
    for url in activeSecurityScopedUrls.values {
      url.stopAccessingSecurityScopedResource()
    }
    activeSecurityScopedUrls.removeAll()
    super.applicationWillTerminate(notification)
  }

  /// Purpose: Forward opened `.myanimeitem` files from Finder into Flutter.
  /// Inputs: `sender`, `filename`.
  /// Returns: `Bool`.
  /// Side effects: Invokes the Flutter file-open channel for supported files.
  /// Notes: Returns `false` for unsupported filenames so AppKit can continue default handling.
  override func application(_ sender: NSApplication, openFile filename: String) -> Bool {
    if filename.hasSuffix(".myanimeitem") {
      let controller = mainFlutterWindow?.contentViewController as? FlutterViewController
      if let messenger = controller?.engine.binaryMessenger {
        let channel = FlutterMethodChannel(name: "com.yuanzhe.my_anime/file_open", binaryMessenger: messenger)
        channel.invokeMethod("openFile", arguments: filename)
      }
      return true
    }
    return false
  }
}
