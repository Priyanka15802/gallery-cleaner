import Flutter
import UIKit

/// The iPhone side of the bridge. It answers questions and decides nothing.
public class EnginePlugin: NSObject, FlutterPlugin, PhoneApi {
  public static func register(with registrar: FlutterPluginRegistrar) {
    PhoneApiSetup.setUp(binaryMessenger: registrar.messenger(), api: EnginePlugin())
    ReminderPhoneApiSetup.setUp(binaryMessenger: registrar.messenger(), api: Reminders())
  }

  func deviceInfo() throws -> DeviceInfo {
    // `utsname` names the exact model, such as "iPhone16,2". UIDevice only says "iPhone".
    var system = utsname()
    uname(&system)
    let machine = withUnsafeBytes(of: &system.machine) { bytes in
      String(decoding: bytes.prefix(while: { $0 != 0 }), as: UTF8.self)
    }
    return DeviceInfo(model: machine, systemVersion: "iOS \(UIDevice.current.systemVersion)")
  }

  func openSystemSettings() throws {
    guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
    UIApplication.shared.open(url)
  }

  func permissionFacts() throws -> PermissionFacts {
    throw notBuilt
  }

  func requestPermission() async throws -> PermissionFacts {
    throw notBuilt
  }

  func listImages(beforeId: Int64?, limit: Int64) async throws -> [GalleryRow] {
    throw notBuilt
  }

  func contentKey(id: Int64) async throws -> FlutterStandardTypedData? {
    throw notBuilt
  }

  func privateFolder() throws -> String {
    throw notBuilt
  }

  func thumbnail(id: Int64, size: Int64) async throws -> FlutterStandardTypedData? {
    throw notBuilt
  }

  private var notBuilt: PigeonError {
    PigeonError(
      code: "not-built", message: "Not built yet. It arrives with task A10.", details: nil)
  }
}
