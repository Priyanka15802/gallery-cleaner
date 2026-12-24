import 'package:pigeon/pigeon.dart';

// How Dart asks the phone to read the words on an image. Android only for now:
// the iPhone side arrives with task A10.
// After a change, run: dart run pigeon --input pigeon/text_messages.dart

@ConfigurePigeon(
  PigeonOptions(
    dartPackageName: 'engine',
    dartOut: 'lib/src/text/text_messages.g.dart',
    kotlinOut: 'android/src/main/kotlin/app/shuddhify/engine/TextMessages.g.kt',
    kotlinOptions: KotlinOptions(
      package: 'app.shuddhify.engine',
      includeErrorClass: false,
    ),
  ),
)
/// Which of the two models on the phone to use.
enum TextScript { latin, devanagari }

/// One line of text and where it is. Positions go from 0 to 1 across and down
/// the image, so they do not depend on the size it was read at.
class TextLine {
  TextLine({
    required this.text,
    required this.left,
    required this.top,
    required this.right,
    required this.bottom,
  });

  final String text;
  final double left;
  final double top;
  final double right;
  final double bottom;
}

@HostApi()
abstract class TextApi {
  /// Reads the image at [uri], a `content://` or `file://` address, after
  /// reducing it to at most [maxPixels] pixels. Null when the image is gone or
  /// damaged. An image without words gives an empty list.
  @asyncCallback
  List<TextLine>? readText(String uri, int maxPixels, TextScript script);
}
