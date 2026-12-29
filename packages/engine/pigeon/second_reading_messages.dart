import 'package:pigeon/pigeon.dart';

// C43: how Dart asks the phone to read the words on an image a second time, in
// another way, for the few images that the first reading could not decide.
// After a change, run: dart run pigeon --input pigeon/second_reading_messages.dart

@ConfigurePigeon(
  PigeonOptions(
    dartPackageName: 'engine',
    dartOut: 'lib/src/scan/second_reading_messages.g.dart',
    kotlinOut:
        'android/src/main/kotlin/app/shuddhify/engine/SecondReadingMessages.g.kt',
    kotlinOptions: KotlinOptions(
      package: 'app.shuddhify.engine',
      includeErrorClass: false,
    ),
    swiftOut: 'ios/engine/Sources/engine/SecondReadingMessages.g.swift',
    swiftOptions: SwiftOptions(includeErrorClass: false),
  ),
)
/// The ways of reading again. Both only change the picture, and the phone's
/// readers then read it as in the first reading.
enum ReadingWay {
  /// Light turned into dark and dark into light.
  inverted,

  /// At each spot only the brightest of red, green and blue, as grey, with its
  /// darkest and lightest hundredth stretched to black and white.
  brightest,
}

/// One line and where it is, from 0 to 1 across and down the image.
class AgainLine {
  AgainLine({
    required this.text,
    required this.confidence,
    required this.left,
    required this.top,
    required this.right,
    required this.bottom,
  });

  final String text;

  /// From 0 to 1, how sure the reader is.
  final double confidence;
  final double left;
  final double top;
  final double right;
  final double bottom;
}

/// What a second reading found. On Android only [lines]. On an iPhone, as in
/// the first reading: Apple's lines, our Hindi reader's lines, and the places
/// where Apple saw writing.
class AgainReading {
  AgainReading({
    required this.lines,
    required this.hindiLines,
    required this.areas,
    required this.width,
    required this.height,
  });

  final List<AgainLine> lines;
  final List<AgainLine> hindiLines;
  final List<AgainBox> areas;

  /// The size of the picture that was read, in pixels.
  final int width;
  final int height;
}

/// A place on the image, from 0 to 1 across and down.
class AgainBox {
  AgainBox({
    required this.left,
    required this.top,
    required this.right,
    required this.bottom,
  });

  final double left;
  final double top;
  final double right;
  final double bottom;
}

@HostApi()
abstract class SecondReadingApi {
  /// Reads the image again in [way]. [id] is a `content://` address on Android
  /// and the photo library's id on an iPhone. Null when the image is gone or
  /// damaged, or when this phone does not know [way].
  @async
  AgainReading? readAgain(String id, ReadingWay way);
}
