// B82: with thousands of images on a shelf the last look before our question takes
// seconds on a slow phone. The button shows it, but never for a moment only.

import 'dart:async';

import 'package:app/l10n/app_text.dart';
import 'package:app/src/app.dart';
import 'package:app/src/pretend_gallery.dart';
import 'package:app/src/routes.dart';
import 'package:app/src/state/phone_notes.dart';
import 'package:contracts/contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

import 'support/move.dart';

class SlowPhone extends PretendGallery {
  SlowPhone()
    : super(count: 300, tick: Duration.zero, startAccess: PhotoAccess.full);

  Duration wait = Duration.zero;

  @override
  Future<List<Finding>> findings(
    Shelf shelf, {
    int offset = 0,
    int limit = 120,
    String? festivalKey,
  }) async {
    if (wait > Duration.zero) await Future<void>.delayed(wait);
    return super.findings(
      shelf,
      offset: offset,
      limit: limit,
      festivalKey: festivalKey,
    );
  }
}

void main() {
  final wheel = find.byType(CircularProgressIndicator);

  for (final (:wait, :shows) in <({Duration wait, bool shows})>[
    (wait: const Duration(seconds: 2), shows: true),
    (wait: const Duration(milliseconds: 200), shows: false),
  ]) {
    testWidgets('a look of ${wait.inMilliseconds} ms before our question '
        '${shows ? 'is shown' : 'is not'}', (tester) async {
      final text = await AppText.delegate.load(const Locale('en'));
      final phone = SlowPhone();
      await tester.pumpWidget(
        GalleryApp(
          engine: phone,
          store: FakeStore(),
          notes: MemoryNotes(),
          locale: const Locale('en'),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(KitButton, text.welcomeButton));
      await tester.pumpAndSettle();
      tester
          .state<NavigatorState>(find.byType(Navigator))
          .pushNamed(Routes.review, arguments: Shelf.goodMorning)
          .ignore();
      await tester.pumpAndSettle();

      phone.wait = wait;
      await tester.tap(moveButton(text));
      await tester.pump(const Duration(milliseconds: 190));
      expect(wheel, findsNothing);
      await tester.pump(const Duration(milliseconds: 120));
      expect(wheel, shows ? findsOneWidget : findsNothing);
      expect(find.text(text.cancel), shows ? findsNothing : findsOneWidget);
      await tester.pump(wait);
      await tester.pumpAndSettle();

      // Our question is open, and nothing turns behind it.
      expect(find.text(text.cancel), findsOneWidget);
      expect(wheel, findsNothing);
      await tester.tap(find.text(text.cancel));
      await tester.pumpAndSettle();
      expect(moveButton(text), findsOneWidget);
    });
  }
}
