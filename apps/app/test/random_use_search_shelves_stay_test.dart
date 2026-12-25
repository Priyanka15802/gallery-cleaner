// Track C, task C23, finding 1 in docs/input/random_use2.md: while the
// search runs, words on Your forwards take another line as their numbers
// grow, and every shelf below them moves.

import 'package:app/l10n/app_text.dart';
import 'package:app/src/app.dart';
import 'package:app/src/pretend_gallery.dart';
import 'package:contracts/contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/visit.dart';

void main() {
  setUpAll(loadFonts);

  for (final (code, size) in const <(String, Size)>[
    ('hi', Size(360, 740)),
    ('en', Size(320, 568)),
    ('ta', Size(360, 740)),
  ]) {
    testWidgets('no shelf moves while the search runs: $code, '
        '${size.width.round()}x${size.height.round()}, text 2x', (
      tester,
    ) async {
      tester.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      final text = await AppText.delegate.load(Locale(code));
      // 300 images, one more step of the search every second: a minute.
      final phone = PretendGallery(
        count: 300,
        startAccess: PhotoAccess.full,
        tick: const Duration(seconds: 1),
      );
      await tester.pumpWidget(
        GalleryApp(engine: phone, store: FakeStore(), locale: Locale(code)),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(text.welcomeButton));
      await tester.pumpAndSettle();

      Map<Shelf, Rect> shelves() => <Shelf, Rect>{
        for (final e in find.byType(SizedBox).evaluate())
          if (e.widget.key case ValueKey<Shelf>(:final value))
            value: tester.getRect(find.byKey(ValueKey<Shelf>(value))),
      };

      // The person only watches. A shelf that is there keeps its place.
      var before = shelves();
      for (var second = 1; second <= 70; second++) {
        await tester.pump(const Duration(seconds: 1));
        await tester.pumpAndSettle();
        // Once it is over, the largest shelf comes first.
        if (find.text(text.scanStop).evaluate().isEmpty) {
          expect(second, greaterThan(20), reason: 'the search was too short');
          break;
        }
        final now = shelves();
        for (final MapEntry(key: shelf, value: was) in before.entries) {
          expect(
            now[shelf]?.topLeft ?? was.topLeft,
            was.topLeft,
            reason:
                'after $second s of the search, ${shelf.name} moved: a line '
                'above it, such as "Still looking" with its numbers or a '
                "shelf's count and size, took another line",
          );
        }
        before = now;
      }
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 5));
    });
  }
}
