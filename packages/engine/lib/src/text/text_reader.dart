import 'text_messages.g.dart';

/// The words on one image, from top to bottom.
final class ImageText {
  const ImageText(this.lines);

  /// Each with its place on the image, for rules that look at the layout.
  final List<TextLine> lines;

  /// Empty when there are no words.
  String get text => lines.map((line) => line.text).join('\n');
}

/// Reads the words on an image with the models on the phone. Android only: the
/// iPhone gets its own reader in A10.
final class TextReader {
  TextReader([TextApi? api]) : _api = api ?? TextApi();

  final TextApi _api;

  static const int _maxPixels = 800000;

  /// Takes a `content://` address. Null when the image is gone or damaged. Any
  /// other failure is thrown, so that nobody takes it for an image without
  /// words. The phone works on two images at a time.
  Future<ImageText?> read(String address) async {
    final lines = await _api.readText(
      address,
      _maxPixels,
      TextScript.devanagari,
    );
    return lines == null ? null : ImageText(lines);
  }
}
