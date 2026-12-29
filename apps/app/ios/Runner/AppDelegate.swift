import Flutter
import StoreKit
import StoreKit
import UIKit
import engine

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    spy()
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

/// Trial only: writes what the shop tells this app to the computer's own disk.
func note(_ line: String) {
  let file = "/tmp/shop.txt"
  if !FileManager.default.fileExists(atPath: file) {
    FileManager.default.createFile(atPath: file, contents: nil)
  }
  guard let out = FileHandle(forWritingAtPath: file) else { return }
  out.seekToEndOfFile()
  out.write("SPY \(Date()) \(line)\n".data(using: .utf8)!)
  out.closeFile()
}

func told(_ result: VerificationResult<Transaction>) -> String {
  switch result {
  case .verified(let t): return "verified \(t.id) revoked=\(t.revocationDate != nil)"
  case .unverified(let t, let error):
    return "UNVERIFIED \(t.id) \(error) signed=\(t.signedDate) now=\(Date())"
  }
}

func spy() {
  note("app starts")
  Task.detached { for await r in Transaction.updates { note("update \(told(r))") } }
  Task.detached {
    var before = ""
    for _ in 0..<200 {
      var has: [String] = []
      for await r in Transaction.currentEntitlements { has.append("has \(told(r))") }
      for await r in Transaction.all { has.append("all \(told(r))") }
      for await r in Transaction.unfinished { has.append("unfinished \(told(r))") }
      let now = has.map { $0.components(separatedBy: " now=")[0] }.joined(separator: "; ")
      if now != before { note("sees [\(now)]") }
      before = now
      try? await Task.sleep(nanoseconds: 500_000_000)
    }
  }
}
