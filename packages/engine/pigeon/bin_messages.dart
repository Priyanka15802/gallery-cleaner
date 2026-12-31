import 'package:pigeon/pigeon.dart';

// How Dart asks Android about its bin. The iPhone has no such bin for apps.
// After a change, run: dart run pigeon --input pigeon/bin_messages.dart

@ConfigurePigeon(
  PigeonOptions(
    dartPackageName: 'engine',
    dartOut: 'lib/src/bin/bin_messages.g.dart',
    kotlinOut: 'android/src/main/kotlin/app/shuddhify/engine/BinMessages.g.kt',
    kotlinOptions: KotlinOptions(
      package: 'app.shuddhify.engine',
      includeErrorClass: false,
    ),
  ),
)
/// What became of the phone's own question.
enum BinAnswer {
  yes,
  no,

  /// No screen was open, or it closed before the person answered.
  noAnswer,
}

/// An image that is in the gallery or in the phone's bin.
class BinRow {
  BinRow({
    required this.id,
    required this.name,
    required this.bytes,
    required this.inBin,
    required this.isFavourite,
  });

  final int id;
  final String name;
  final int bytes;
  final bool inBin;
  final bool isFavourite;
}

/// The phone asks the person each time, once for the whole list, and has
/// finished before the answer arrives. It may still leave some images as they
/// were, so [look] at them afterwards.
@HostApi()
abstract class BinApi {
  /// Leaves out images that are gone or not shared with us.
  @async
  List<BinRow> look(List<int> ids);

  @async
  BinAnswer moveIn(List<int> ids);

  @async
  BinAnswer bringBack(List<int> ids);

  @async
  BinAnswer deleteForGood(List<int> ids);
}
