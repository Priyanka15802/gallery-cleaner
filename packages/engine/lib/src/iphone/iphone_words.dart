import 'dart:math';

import 'iphone_messages.g.dart';

/// The words on an image, put together from Apple's lines and from ours.
///
/// Apple's Vision knows no Devanagari. It overlooks such lines or answers with
/// Latin letters that mean nothing. So where our own reader is sure of a Hindi
/// line, that line counts.
final class IphoneWords {
  factory IphoneWords.from(PhotoReading reading) {
    final own = reading.hindiLines;
    final lines = <ReadLine>[
      for (final line in own ?? const <ReadLine>[])
        if (line.confidence >= surelyHindi && _isHindi(line.text)) line,
    ];
    void addMissing(Iterable<ReadLine> more) => lines.addAll(<ReadLine>[
      for (final line in more)
        if (!lines.any((other) => _samePlace(line.box, other.box))) line,
    ]);
    addMissing(reading.lines.where((l) => l.confidence >= surelyLatin));
    // Our reader knows Latin letters too, and sees some that Apple overlooks.
    addMissing(<ReadLine>[
      for (final line in own ?? const <ReadLine>[])
        if (line.confidence >= surelyOwnLatin && _isWriting(line.text)) line,
    ]);

    final writing = own == null
        ? reading.textAreas
        : <FoundBox>[
            for (final line in own)
              if (_isWriting(line.text) || _isStrange(line, reading)) line.box,
            // Apple sees writing where our finder found nothing to look at.
            for (final area in reading.textAreas)
              if (!own.any((line) => _samePlace(area, line.box))) area,
          ];
    return IphoneWords._(
      _inOrder(lines),
      hasUnread: writing.any(
        (box) => !lines.any((line) => _samePlace(box, line.box)),
      ),
    );
  }

  const IphoneWords._(this.text, {required this.hasUnread});

  final String text;

  /// There is writing that neither of the two could read, such as Tamil.
  final bool hasUnread;

  /// Gujarati or Punjabi letters come out as Hindi ones too, but mostly less
  /// sure than this.
  static const double surelyHindi = 0.8;

  /// Vision answers with 0.3, 0.5 or 1.
  static const double surelyLatin = 0.5;
  static const double surelyOwnLatin = 0.9;

  /// Mostly Devanagari. The reader knows some Latin too, but Apple reads that
  /// better.
  static bool _isHindi(String text) =>
      _devanagari.allMatches(text).length > _latin.allMatches(text).length;

  static final RegExp _devanagari = RegExp('[\u0900-\u097f]');
  static final RegExp _latin = RegExp('[A-Za-z]');

  /// Flowers and dots come out as "x", "OO" or "eee".
  static bool _isWriting(String text) {
    final letters = _letter
        .allMatches(text.toLowerCase())
        .map((match) => match[0])
        .toList();
    return letters.length >= 3 && letters.toSet().length >= 2;
  }

  /// Some scripts, such as Telugu, come out as nothing at all. A flower does
  /// too, but it is rarely as wide as a line, and Apple sees no writing there.
  static bool _isStrange(ReadLine line, PhotoReading reading) {
    final width = (line.box.right - line.box.left) * reading.previewWidth;
    final height = (line.box.bottom - line.box.top) * reading.previewHeight;
    return width > height * 3 &&
        reading.textAreas.any((area) => _samePlace(area, line.box));
  }

  static final RegExp _letter = RegExp('[A-Za-z\u0900-\u097f]');

  /// At least half of the smaller box lies in the other one.
  static bool _samePlace(FoundBox a, FoundBox b) {
    final width = min(a.right, b.right) - max(a.left, b.left);
    final height = _sharedHeight(a, b);
    if (width <= 0 || height <= 0) return false;
    return width * height * 2 >= min(_size(a), _size(b));
  }

  static double _sharedHeight(FoundBox a, FoundBox b) =>
      min(a.bottom, b.bottom) - max(a.top, b.top);

  static double _size(FoundBox box) =>
      (box.right - box.left) * (box.bottom - box.top);

  /// From the top left, as a person reads. Our finder often gives each word of
  /// a line its own box.
  static String _inOrder(List<ReadLine> lines) {
    lines.sort((a, b) => a.box.top.compareTo(b.box.top));
    final rows = <List<ReadLine>>[];
    for (final line in lines) {
      final row = rows
          .where((row) => _isSameRow(row.first.box, line.box))
          .firstOrNull;
      row == null ? rows.add(<ReadLine>[line]) : row.add(line);
    }
    for (final row in rows) {
      row.sort((a, b) => a.box.left.compareTo(b.box.left));
    }
    return rows.map((row) => row.map((line) => line.text).join(' ')).join('\n');
  }

  static bool _isSameRow(FoundBox a, FoundBox b) =>
      _sharedHeight(a, b) * 2 >= min(a.bottom - a.top, b.bottom - b.top);
}
