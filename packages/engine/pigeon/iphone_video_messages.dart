import 'package:pigeon/pigeon.dart';

// What Dart asks of the iPhone about videos only. `IphoneApi` answers the rest:
// its ids, rows, content keys, previews and Recently Deleted take a video too.
// After a change, run:
// dart run pigeon --input pigeon/iphone_video_messages.dart

@ConfigurePigeon(
  PigeonOptions(
    dartPackageName: 'engine',
    dartOut: 'lib/src/iphone/iphone_video_messages.g.dart',
    swiftOut: ['ios/engine/Sources/engine/IphoneVideoMessages.g.swift'],
    swiftOptions: SwiftOptions(includeErrorClass: false),
  ),
)
@HostApi()
abstract class IphoneVideoApi {
  /// The newest first. All videos when [albumId] is null.
  @async
  List<String> videoIds(String? albumId);

  /// The size of the file. Null when it is only in iCloud, or gone.
  @async
  int? videoBytes(String id);
}
