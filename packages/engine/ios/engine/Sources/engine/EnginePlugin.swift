import Flutter
import Photos
import UIKit

/// The iPhone side of the bridge. It answers questions and decides nothing.
public class EnginePlugin: NSObject, FlutterPlugin, PhoneApi {
  public static func register(with registrar: FlutterPluginRegistrar) {
    PhoneApiSetup.setUp(binaryMessenger: registrar.messenger(), api: EnginePlugin())
    IphoneApiSetup.setUp(binaryMessenger: registrar.messenger(), api: PhotoLibrary())
    SecondReadingApiSetup.setUp(binaryMessenger: registrar.messenger(), api: SecondReading())
    IphoneVideoApiSetup.setUp(binaryMessenger: registrar.messenger(), api: VideoLibrary())
    ReminderPhoneApiSetup.setUp(binaryMessenger: registrar.messenger(), api: Reminders())
    LaterSearchApiSetup.setUp(binaryMessenger: registrar.messenger(), api: LaterSearch())
    ConditionApiSetup.setUp(binaryMessenger: registrar.messenger(), api: Condition())
  }

  /// Call this before the app has finished launching. The phone may then finish a search
  /// that the person has started, while it charges. [registerPlugins] is given an engine
  /// without a screen. `Info.plist` needs two entries for this, see `LaterSearch.swift`.
  @MainActor
  public static func finishSearchesWhileCharging(
    registerPlugins: @escaping (FlutterPluginRegistry) -> Void
  ) {
    LaterSearch.allow(registerPlugins)
  }

  #if targetEnvironment(simulator)
    /// For the lab app. False when the app has opened its database already.
    @MainActor
    public static func finishSearchNow() -> Bool { LaterSearch.startNow() }
  #endif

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
    facts(PHPhotoLibrary.authorizationStatus(for: .readWrite))
  }

  func requestPermission() async throws -> PermissionFacts {
    facts(await PHPhotoLibrary.requestAuthorization(for: .readWrite))
  }

  /// The iPhone asks only once. After a no, only the settings can change it.
  private func facts(_ status: PHAuthorizationStatus) -> PermissionFacts {
    let refused = status == .denied || status == .restricted
    return PermissionFacts(
      all: status == .authorized,
      selected: status == .limited,
      asked: status != .notDetermined,
      refused: refused,
      wouldExplain: refused ? false : nil
    )
  }

  func privateFolder() throws -> String {
    var folder = try FileManager.default.url(
      for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true
    ).appendingPathComponent("engine", isDirectory: true)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    // Only once, because a full phone may refuse it, and its bin must still open.
    let known = try? folder.resourceValues(forKeys: [.isExcludedFromBackupKey])
    if known?.isExcludedFromBackup != true {
      var values = URLResourceValues()
      values.isExcludedFromBackup = true
      try folder.setResourceValues(values)
    }
    return folder.path
  }

  // Android's gallery. The iPhone's has text for ids, so `PhotoLibrary` answers instead.

  func listImages(beforeId: Int64?, limit: Int64) async throws -> [GalleryRow] {
    throw androidOnly
  }

  func contentKey(id: Int64) async throws -> FlutterStandardTypedData? {
    throw androidOnly
  }

  func thumbnail(id: Int64, size: Int64) async throws -> FlutterStandardTypedData? {
    throw androidOnly
  }

  private var androidOnly: PigeonError {
    PigeonError(code: "android-only", message: "On an iPhone, use IphoneApi.", details: nil)
  }
}
