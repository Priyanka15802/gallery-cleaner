import 'package:pigeon/pigeon.dart';

// How warm the phone is and how full its battery, so that a search spares it.
// After a change, run: dart run pigeon --input pigeon/condition_messages.dart

@ConfigurePigeon(
  PigeonOptions(
    dartPackageName: 'engine',
    dartOut: 'lib/src/scan/condition_messages.g.dart',
    kotlinOut:
        'android/src/main/kotlin/app/shuddhify/engine/ConditionMessages.g.kt',
    kotlinOptions: KotlinOptions(
      package: 'app.shuddhify.engine',
      includeErrorClass: false,
    ),
    swiftOut: 'ios/engine/Sources/engine/ConditionMessages.g.swift',
    swiftOptions: SwiftOptions(includeErrorClass: false),
  ),
)
class ConditionFacts {
  ConditionFacts({
    required this.heat,
    required this.batteryPercent,
    required this.isPluggedIn,
  });

  /// The phone's own number. Android's thermal status goes from 0 to 6, the
  /// iPhone's thermal state from 0 to 3.
  final int heat;

  /// Null when the phone does not say.
  final int? batteryPercent;
  final bool isPluggedIn;
}

@HostApi()
abstract class ConditionApi {
  ConditionFacts condition();
}
