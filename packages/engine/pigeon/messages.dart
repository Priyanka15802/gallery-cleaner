import 'package:pigeon/pigeon.dart';

// What Dart may ask of the phone. Keep it thin: no decisions on the other side.
// After a change, run: dart run pigeon --input pigeon/messages.dart

@ConfigurePigeon(
  PigeonOptions(
    dartPackageName: 'engine',
    dartOut: 'lib/src/messages.g.dart',
    kotlinOut: 'android/src/main/kotlin/app/shuddhify/engine/Messages.g.kt',
    kotlinOptions: KotlinOptions(package: 'app.shuddhify.engine'),
    swiftOut: ['ios/engine/Sources/engine/Messages.g.swift'],
  ),
)
/// The phone the engine runs on. Shown in the lab app next to timings.
class DeviceInfo {
  DeviceInfo({required this.model, required this.systemVersion});

  final String model;

  /// For example `Android 16 (API 36)` or `iOS 26.1`.
  final String systemVersion;
}

@HostApi()
abstract class PhoneApi {
  DeviceInfo deviceInfo();

  /// Opens this app's page in the system settings.
  void openSystemSettings();
}
