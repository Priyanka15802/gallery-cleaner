import 'dart:math';

import 'iphone_messages.g.dart';

/// The words on an image, put together from Apple's lines and from ours.
///
/// Apple's Vision knows no Devanagari. It overlooks such lines or answers with
/// Latin letters that mean nothing. So where our own reader is sure of a Hindi
/// line, that line counts.
final class IphoneWords {
  factory IphoneWords.from(PhotoReading reading) {
    final own = reading.hindiLines ?? const <ReadLine>[];
    bool isSureHindi(ReadLine line) =>
        line.confidence >= surelyHindi && _isHindi(line.text);
    // Our reader knows Latin letters too, and sees some that Apple overlooks.
    bool isSureLatin(ReadLine line) =>
        line.confidence >= surelyOwnLatin && _isWriting(line.text);

    final hindi = own.where(isSureHindi).toList();
    final lines = List.of(hindi);
    void addMissing(Iterable<ReadLine> more) => lines.addAll(<ReadLine>[
      for (final line in more)
        if (!_isCovered(line.box, lines)) line,
    ]);
    addMissing(reading.lines.where((l) => l.confidence >= probablyLatin));
    addMissing(own.where(isSureLatin));
    final text = _inOrder(lines);

    final writing = <FoundBox>[
      for (final line in own)
        if (_isWriting(line.text) || _isStrange(line, reading)) line.box,
      // Apple sees writing where our finder found nothing to look at.
      for (final area in reading.textAreas)
        if (!_isCovered(area, own)) area,
    ];
    final sure = own.where((l) => isSureHindi(l) || isSureLatin(l)).toList();
    final guesses = reading.lines.where((l) => l.confidence < surelyLatin);
    final seesUnread =
        _mayBeOtherScript(hindi) ||
        writing.any((box) => !_isCovered(box, lines)) ||
        guesses.any((guess) => !_isCovered(guess.box, sure));
    return IphoneWords._(
      text,
      seesUnread: seesUnread,
      // An image without a word may have been overlooked by both.
      hasUnread: seesUnread || text.trim().isEmpty,
    );
  }

  const IphoneWords._(
    this.text, {
    required this.seesUnread,
    required this.hasUnread,
  });

  final String text;

  /// Writing was seen that neither of the two could read for sure, or that may be
  /// in a script that neither knows.
  final bool seesUnread;

  /// There is, or may be, writing that neither of the two could read, such as
  /// Tamil.
  final bool hasUnread;

  /// Gujarati or Punjabi letters come out as Hindi ones too, but mostly less
  /// sure than this.
  static const double surelyHindi = 0.8;

  /// Our reader makes well-formed nonsense of a Gujarati, Punjabi or Bengali card:
  /// "જય માતાજી" came out as "४थ भाताछ" with 0.81, and the "सुप्रभात" beside it
  /// was right. A single line may be that unsure in Hindi too, but all lines
  /// together rarely are. On drawn cards (C37), 73 of 86 without any Hindi
  /// were below this, and 61 of 577 with Hindi.
  static const double surelyHindiCard = 0.9;

  static bool _mayBeOtherScript(List<ReadLine> hindi) {
    if (hindi.isEmpty) return false;
    var letters = 0;
    var sure = 0.0;
    for (final line in hindi) {
      letters += line.text.length;
      sure += line.confidence * line.text.length;
    }
    return sure < surelyHindiCard * letters;
  }

  /// Vision answers with 0.3, 0.5 or 1. A guess of 0.5 is used for its words,
  /// but only our reader can confirm it.
  static const double probablyLatin = 0.5;
  static const double surelyLatin = 0.9;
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

  static bool _isCovered(FoundBox box, List<ReadLine> lines) =>
      lines.any((line) => _samePlace(box, line.box));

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
