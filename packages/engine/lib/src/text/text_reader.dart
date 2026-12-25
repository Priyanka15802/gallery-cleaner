import 'text_messages.g.dart';

/// The words on one image, from top to bottom.
final class ImageText {
  const ImageText(this.lines);

  /// Each with its place on the image, for rules that look at the layout.
  final List<TextLine> lines;

  /// Empty when there are no words.
  String get text => lines.map((line) => line.text).join('\n');
}

/// Reads the words on an image with the model in the app. Android only: the
/// iPhone has its own reader.
final class TextReader {
  TextReader([TextApi? api]) : _api = api ?? TextApi();

  final TextApi _api;

  /// On the test gallery, twice as many took longer and read no better.
  static const int _maxPixels = 800000;

  /// Takes a `content://` address. Null when the image is gone or damaged. Any
  /// other failure is thrown, so that nobody takes it for an image without
  /// words. One [reader] works on one image at a time. On an emulator it kept
  /// four processors busy, and more of them were no quicker. A phone with eight
  /// gained a sixth from a second one.
  ///
  /// Reads only the part from [top] to [bottom], from 0 to 1 down the image.
  Future<ImageText?> read(
    String address, {
    int reader = 0,
    double top = 0,
    double bottom = 1,
  }) async {
    final lines = await _api.readText(
      address,
      _maxPixels,
      reader,
      top,
      bottom,
    );
    if (lines == null) return null;
    return ImageText(<TextLine>[
      for (final line in lines) line..text = withoutBengaliDigits(line.text),
    ]);
  }
}

final RegExp _bengaliLetter = RegExp('[\u0980-\u09e5\u09f0-\u09ff]');
final RegExp _sInAWord = RegExp('\u09e7(?=[A-Za-z])');

/// The model also knows Bengali, and takes 0, 8 and S for the Bengali digits
/// that look like them: "Bill No: 0০০85733" or "১hubh Prabhat". This puts back
/// what was drawn. Lines in Bengali stay as they are.
String withoutBengaliDigits(String line) {
  if (_bengaliLetter.hasMatch(line)) return line;
  return line
      .replaceAll(_sInAWord, 'S')
      .replaceAll('\u09e6', '0')
      // The Bengali 4 has the shape of an 8.
      .replaceAll('\u09ea', '8');
}
