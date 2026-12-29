import Flutter
import StoreKit
import UIKit
import engine

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    EnginePlugin.finishSearchesWhileCharging { GeneratedPluginRegistrant.register(with: $0) }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    // The other side is lib/src/widgets/screen_on.dart.
    FlutterMethodChannel(
      name: "app/screen",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    ).setMethodCallHandler { call, result in
      guard call.method == "keepOn", let on = call.arguments as? Bool else {
        return result(FlutterMethodNotImplemented)
      }
      UIApplication.shared.isIdleTimerDisabled = on
      result(nil)
    }
    // The other side is lib/src/state/phone_tired.dart.
    FlutterMethodChannel(
      name: "app/tired",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    ).setMethodCallHandler { call, result in
      guard call.method == "read" else { return result(FlutterMethodNotImplemented) }
      let device = UIDevice.current
      device.isBatteryMonitoringEnabled = true
      // The search rests below 15 per cent without a charger (pace.dart).
      let low =
        ProcessInfo.processInfo.isLowPowerModeEnabled
        || (device.batteryLevel >= 0 && device.batteryLevel < 0.15
          && device.batteryState == .unplugged)
      let warm =
        ProcessInfo.processInfo.thermalState.rawValue
        >= ProcessInfo.ThermalState.serious.rawValue
      result(low || warm)
    }
    // The other side is lib/src/state/mail_app.dart.
    FlutterMethodChannel(
      name: "app/mail",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    ).setMethodCallHandler { call, result in
      switch call.method {
      case "model":
        // Such as "iPhone17,3". UIDevice only says "iPhone".
        var system = utsname()
        uname(&system)
        result(
          withUnsafeBytes(of: &system.machine) {
            String(decoding: $0.prefix { $0 != 0 }, as: UTF8.self)
          })
      case "open":
        guard let link = call.arguments as? String, let mail = URL(string: link) else {
          return result(false)
        }
        UIApplication.shared.open(mail) { opened in result(opened) }
      default:
        result(FlutterMethodNotImplemented)
      }
    }
    // The other side is lib/src/state/rating_question.dart.
    FlutterMethodChannel(
      name: "app/shop",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    ).setMethodCallHandler { call, result in
      guard call.method == "ask" else { return result(FlutterMethodNotImplemented) }
      let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
      guard let scene = scenes.first(where: { $0.activationState == .foregroundActive }) else {
        return result(false)
      }
      AppStore.requestReview(in: scene)
      result(true)
    }
  }
}
