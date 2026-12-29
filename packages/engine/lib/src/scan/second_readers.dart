import 'package:flutter/foundation.dart';

import '../iphone/iphone_messages.g.dart';
import '../iphone/iphone_words.dart';
import '../text/text_messages.g.dart';
import '../text/text_reader.dart';
import 'second_reading.dart';
import 'second_reading_messages.g.dart';

/// C43: the second reading of this phone, or null where there is none.
ReadsAgain? readsAgainOnThisPhone() => switch (defaultTargetPlatform) {
  TargetPlatform.android => PhoneReadsAgain(),
  TargetPlatform.iOS => IphoneReadsAgain(),
  _ => null,
};

/// Both phones read again in the same two ways, which on the drawn cards of C37
/// found the most on both without a wrong tick (`docs/input/cards_trial.md`):
/// the picture with light and dark turned round, then with only the brightest
/// colour at each spot.
const List<ReadingWay> waysToReadAgain = <ReadingWay>[
  ReadingWay.inverted,
  ReadingWay.brightest,
];

/// Android: read by the engine's own reader. On the drawn cards the two ways
/// together found 55 more of 950 forwards.
final class PhoneReadsAgain implements ReadsAgain {
  PhoneReadsAgain([SecondReadingApi? api]) : _api = api ?? SecondReadingApi();

  final SecondReadingApi _api;

  @override
  List<Future<AgainWords?> Function()> readingsOf(String id) =>
      <Future<AgainWords?> Function()>[
        for (final way in waysToReadAgain) () => _read(id, way),
      ];

  Future<AgainWords?> _read(String id, ReadingWay way) async {
    final found = await _api.readAgain(
      'content://media/external/images/media/$id',
      way,
    );
    if (found == null) return null;
    // As the first reading counts them, so that the same rules decide.
    final words = ImageText(<TextLine>[
      for (final line in found.lines)
        TextLine(
          text: withoutBengaliDigits(line.text),
          left: line.left,
          top: line.top,
          right: line.right,
          bottom: line.bottom,
          confidence: line.confidence,
        ),
    ]);
    return (text: words.text, seesUnread: words.seesUnread, hasUnread: false);
  }
}

/// iPhone: read by our Hindi reader alone, with where Apple's Vision finds
/// writing, and put together as in the first reading. On the drawn cards the
/// two ways together found 76 more of 950 forwards; Vision's own words added
/// nothing there, and took about as long again.
final class IphoneReadsAgain implements ReadsAgain {
  IphoneReadsAgain([SecondReadingApi? api]) : _api = api ?? SecondReadingApi();

  final SecondReadingApi _api;

  @override
  List<Future<AgainWords?> Function()> readingsOf(String id) =>
      <Future<AgainWords?> Function()>[
        for (final way in waysToReadAgain) () => _read(id, way),
      ];

  Future<AgainWords?> _read(String id, ReadingWay way) async {
    final found = await _api.readAgain(id, way);
    if (found == null) return null;
    FoundBox box(double left, double top, double right, double bottom) =>
        FoundBox(left: left, top: top, right: right, bottom: bottom);
    List<ReadLine> lines(List<AgainLine> all) => <ReadLine>[
      for (final line in all)
        ReadLine(
          text: line.text,
          confidence: line.confidence,
          box: box(line.left, line.top, line.right, line.bottom),
        ),
    ];
    final words = IphoneWords.from(
      PhotoReading(
        isFavourite: false,
        faces: const <FoundBox>[],
        lines: lines(found.lines),
        textAreas: <FoundBox>[
          for (final area in found.areas)
            box(area.left, area.top, area.right, area.bottom),
        ],
        hindiLines: lines(found.hindiLines),
        labels: const <ImageLabel>[],
        // Only its shape counts here.
        previewWidth: found.width,
        previewHeight: found.height,
        previewRgba: Uint8List(0),
      ),
    );
    return (
      text: words.text,
      seesUnread: words.seesUnread,
      hasUnread: words.hasUnread,
    );
  }
}
