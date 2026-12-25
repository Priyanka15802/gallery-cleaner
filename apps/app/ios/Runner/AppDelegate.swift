import Flutter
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
  }
}
