import 'package:flutter/foundation.dart';

import '../text/text_messages.g.dart';
import '../text/text_reader.dart';
import 'second_reading.dart';
import 'second_reading_messages.g.dart';

/// C43: the second reading of this phone, or null where there is none.
ReadsAgain? readsAgainOnThisPhone() => switch (defaultTargetPlatform) {
  TargetPlatform.android => PhoneReadsAgain(),
  _ => null,
};

/// Android: the picture with light and dark turned round, then with only the
/// brightest colour at each spot, both read by the engine's own reader. On the
/// drawn cards of C37 the two together found 55 more of 950 forwards and
/// ticked nothing wrongly (`docs/input/cards_trial.md`).
final class PhoneReadsAgain implements ReadsAgain {
  PhoneReadsAgain([SecondReadingApi? api]) : _api = api ?? SecondReadingApi();

  final SecondReadingApi _api;

  static const List<ReadingWay> ways = <ReadingWay>[
    ReadingWay.inverted,
    ReadingWay.brightest,
  ];

  @override
  List<Future<AgainWords?> Function()> readingsOf(String id) =>
      <Future<AgainWords?> Function()>[
        for (final way in ways) () => _read(id, way),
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
