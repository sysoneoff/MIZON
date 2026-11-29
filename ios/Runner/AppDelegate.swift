import Flutter
import UIKit
import UserNotifications
@main
@objc class AppDelegate: FlutterAppDelegate {
    private var privacyCover: UIView?
    override func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        GeneratedPluginRegistrant.register(with: self)
        UNUserNotificationCenter.current().delegate = self
        if let controller = window?.rootViewController as? FlutterViewController {
            let channel = FlutterMethodChannel(name: "uz.sysone.mizon/privacy", binaryMessenger: controller.binaryMessenger)
            channel.setMethodCallHandler { [weak self] call, result in
                switch call.method {
                case "timezone": result(TimeZone.current.identifier)
                case "uptime": result(Int64(ProcessInfo.processInfo.systemUptime * 1000))
                case "protect": result(nil) // iOS does not expose screenshot blocking.
                case "obscure":
                    let args = call.arguments as? [String: Any]
                    self?.cover(args?["enabled"] as? Bool ?? true); result(nil)
                case "excludeBackup":
                    let args = call.arguments as? [String: Any]
                    if let path = args?["path"] as? String {
                        var url = URL(fileURLWithPath: path)
                        var values = URLResourceValues(); values.isExcludedFromBackup = true
                        do { try url.setResourceValues(values); result(nil) }
                        catch { result(FlutterError(code: "BACKUP_EXCLUSION", message: "Unable to exclude local data", details: nil)) }
                    } else { result(FlutterError(code: "PATH", message: "Missing app support path", details: nil)) }
                default: result(FlutterMethodNotImplemented)
                }
            }
        }
        return super.application(application, didFinishLaunchingWithOptions: launchOptions)
    }
    private func cover(_ enabled: Bool) {
        if enabled, privacyCover == nil, let window = window {
            let cover = UIView(frame: window.bounds)
            cover.backgroundColor = UIColor(red: 16/255.0, green: 20/255.0, blue: 31/255.0, alpha: 1)
            cover.autoresizingMask = [.flexibleWidth, .flexibleHeight]
            window.addSubview(cover); privacyCover = cover
        } else if !enabled { privacyCover?.removeFromSuperview(); privacyCover = nil }
    }
    override func applicationWillResignActive(_ application: UIApplication) { cover(true); super.applicationWillResignActive(application) }
    override func applicationDidBecomeActive(_ application: UIApplication) { super.applicationDidBecomeActive(application); cover(false) }
}
