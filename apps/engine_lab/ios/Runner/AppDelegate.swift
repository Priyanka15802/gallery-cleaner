import Flutter
import Photos
import UIKit
import UserNotifications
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
    #if targetEnvironment(simulator)
      if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "Lab") {
        prepareGallery(registrar.messenger())
      }
    #endif
  }
}

#if targetEnvironment(simulator)
  /// Gives the drawn images what a real library has: dates, and WhatsApp's album.
  private func prepareGallery(_ messenger: FlutterBinaryMessenger) {
    FlutterMethodChannel(name: "lab", binaryMessenger: messenger).setMethodCallHandler {
      call, reply in
      if call.method == "environment" {
        return reply(ProcessInfo.processInfo.environment)
      }
      if call.method == "finishSearch" {
        return reply(MainActor.assumeIsolated { EnginePlugin.finishSearchNow() })
      }
      if call.method == "notices" {
        return UNUserNotificationCenter.current().getDeliveredNotifications { shown in
          let words = shown.map { "\($0.request.content.title): \($0.request.content.body)" }
          DispatchQueue.main.async { reply(words) }
        }
      }
      if call.method == "add" {
        return addImages(call.arguments as? [String] ?? [], reply)
      }
      let wanted = call.arguments as? [String: Any]
      let dates = wanted?["dates"] as? [String: Int] ?? [:]
      let albums = wanted?["albums"] as? [String: [String]] ?? [:]
      PHPhotoLibrary.shared().performChanges {
        let all = PHAsset.fetchAssets(withLocalIdentifiers: Array(dates.keys), options: nil)
        all.enumerateObjects { asset, _, _ in
          guard let seconds = dates[asset.localIdentifier] else { return }
          PHAssetChangeRequest(for: asset).creationDate =
            Date(timeIntervalSince1970: TimeInterval(seconds))
        }
        for (title, ids) in albums {
          PHAssetCollectionChangeRequest.creationRequestForAssetCollection(withTitle: title)
            .addAssets(PHAsset.fetchAssets(withLocalIdentifiers: ids, options: nil))
        }
      } completionHandler: { _, error in
        DispatchQueue.main.async { reply(error.map { "\($0)" }) }
      }
    }
  }

  /// Puts these files into the library, each with its own name.
  private func addImages(_ paths: [String], _ reply: @escaping FlutterResult) {
    PHPhotoLibrary.shared().performChanges {
      for path in paths {
        let file = URL(fileURLWithPath: path)
        let options = PHAssetResourceCreationOptions()
        options.originalFilename = file.lastPathComponent
        PHAssetCreationRequest.forAsset().addResource(with: .photo, fileURL: file, options: options)
      }
    } completionHandler: { _, error in
      DispatchQueue.main.async { reply(error.map { "\($0)" }) }
    }
  }
#endif
