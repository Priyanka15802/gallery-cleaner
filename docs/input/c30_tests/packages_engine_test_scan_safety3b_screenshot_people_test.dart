// C30, second part (27 December 2026). Copy to
// packages/engine/test/scan/safety3b_screenshot_people_test.dart and run
// `flutter test test/scan/safety3b_screenshot_people_test.dart` in
// packages/engine. It fails on main at d74061f.
//
// A screenshot is offered under "Screenshots" when "nobody is on it"
// (`DecisionRules.isOldScreenshot`). That is known from the first look only:
// the closer look, which exists because the first one misses people who are
// small on the picture, is never made for a screenshot that is offered
// (`DecisionRules.lookNeeded` returns `none` when `decide` is null). So a
// screenshot of a reel or a video with the family in it, far away, is offered,
// and "Tick all" beside its year ticks it.
import 'package:contracts/contracts.dart';
import 'package:engine/src/guards/safety_facts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'fake_phone.dart';

void main() {
  setUpAll(sqfliteFfiInit);

  FakeImage shot(String words, {required bool personFarAway}) => FakeImage(
    words: words,
    folder: 'Pictures/Screenshots/',
    addedAt: DateTime(2024, 3, 9, 8),
  )..closer = CloserLook(showsPerson: personFarAway);

  test(
    'a screenshot is offered only once the closer look found nobody',
    () async {
      final phone = FakePhone({
        1: shot(
          'Settings\nBluetooth\nDisplay and brightness',
          personFarAway: false,
        ),
        // A frame of a video and of a reel, with the family small in it.
        2: shot('Trending videos\nSubscribe\n1.2M views', personFarAway: true),
        3: shot(
          'Reels\nFollow\n45K likes\nOriginal audio',
          personFarAway: true,
        ),
      });
      addTearDown(phone.throwAway);
      final engine = phone.engine();
      expect((await engine.scan().last).stage, ScanStage.done);

      final offered = [for (final f in await engine.screenshots()) f.item.id];
      expect(offered, contains('1'), reason: 'the rules offer this page');
      expect(
        offered,
        isNot(contains('2')),
        reason: 'the closer look would have found a person on it',
      );
      expect(offered, isNot(contains('3')));
      // Today no screenshot that is offered gets the closer look at all.
      expect(phone.closer.toSet().intersection({2, 3}), isNotEmpty);
    },
  );
}
