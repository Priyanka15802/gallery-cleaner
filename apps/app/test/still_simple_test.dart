import 'package:app/l10n/app_text.dart';
import 'package:app/src/app.dart';
import 'package:app/src/app_scope.dart';
import 'package:app/src/state/phone_notes.dart';
import 'package:app/src/widgets/kept_photo_card.dart';
import 'package:app/src/widgets/rating_card.dart';
import 'package:contracts/contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

import 'support/memory_phone.dart';
import 'support/visit.dart';

/// How many words each state of Your forwards and of Done had in English on 26
/// December, before the six new parts of B40 to B45. When one needs more, say
/// why in docs/DECISIONS_B.md.
///
/// "Where the space is" leads the list under the shelves (B51). With the size
/// of the images from chats it has 9 words.
const Map<String, int> _words = <String, int>{
  // The size of the images from chats, on the first card (B40).
  'scan_start': 133,
  'scan': 132,
  // One line instead of two (B53).
  'scan_behind': 119,
  'scan_warm': 134,
  'scan_battery': 133,
  'scan_notice': 132,
  'scan_notice_blocked': 132,
  'scan_stopped': 133,
  'scan_over': 137,
  'scan_after_first': 121,
  'scan_few': 110,
  'scan_failed': 25,
  'done': 63,
  'done_early': 93,
  'done_notice': 93,
  'videos_done': 33,
  // The row Screenshots: 2 more.
  'nothing_found': 20,
  'nothing_in_some': 33,
  // The rows Screenshots, the year and where the space is: 15 more.
  'shelves': 133,
  'year_line': 133,
  // Without the card about Pro there were 36: The photo and both ways out.
  'done_kept': 53,
  // The question and its two answers.
  'done_rating': 47,
};

/// Everything that can be read on the screen, also below its edge.
int _count(WidgetTester tester) {
  var count = 0;
  void visit(Element element) {
    final widget = element.widget;
    // Keeps its room, but nobody sees it.
    if (widget is Visibility && !widget.visible) return;
    if (widget is Icon) return;
    if (widget is RichText) {
      count += widget.text
          .toPlainText()
          .split(RegExp(r'\s+'))
          .where((word) => word.isNotEmpty)
          .length;
    }
    element.debugVisitOnstageChildren(visit);
  }

  tester.binding.rootElement!.debugVisitOnstageChildren(visit);
  return count;
}

void main() {
  setUpAll(loadFonts);

  testWidgets('no state has more words than on 26 December', (tester) async {
    final seen = <String>{};
    const look = Look(locale: Locale('en'));
    await visitScreens(tester, look, (name) async {
      final most = _words[name];
      if (most == null) return;
      seen.add(name);
      expect(_count(tester), lessThanOrEqualTo(most), reason: name);
    });
    expect(seen, _words.keys.toSet());
  });

  testWidgets('Done asks for one thing at a time: Pro, then a rating, then an '
      'own photo', (tester) async {
    tester.view
      ..physicalSize = const Size(360, 740)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final text = await AppText.delegate.load(const Locale('en'));
    final notes = MemoryNotes();
    // So that the first clean could bring all three.
    await notes.write('cleans', '2');
    await tester.pumpWidget(
      GalleryApp(
        engine: MemoryPhone(),
        store: FakeStore(),
        notes: notes,
        locale: const Locale('en'),
        now: () => DateTime(2026, 12, 28),
      ),
    );
    await tester.pumpAndSettle();

    final asks = <String, Finder>{
      'pro': find.text(text.doneProTitle),
      'rating': find.byType(RatingCard),
      'photo': find.byType(KeptPhotoCard),
    };
    for (final only in <String?>['pro', 'rating', 'photo', null]) {
      final navigator = tester.state<NavigatorState>(find.byType(Navigator));
      // As the question before a move does it.
      await AppScope.of(navigator.context).keptPhoto.prepare(<String>['moved']);
      navigator
          .pushNamed(
            '/done',
            arguments: const BinResult(
              changedIds: <String>['moved'],
              failedIds: <String>[],
              bytes: 1000,
            ),
          )
          .ignore();
      await tester.pumpAndSettle();
      expect(find.text(text.doneTitle), findsOneWidget);
      for (final MapEntry(key: name, value: card) in asks.entries) {
        expect(
          card,
          name == only ? findsOneWidget : findsNothing,
          reason: '$name, when it is the turn of $only',
        );
      }
      final share = tester.widget<KitButton>(
        find.widgetWithText(KitButton, text.shareOffer),
      );
      expect((share.kind, share.wide), (KitButtonKind.quiet, false));
      navigator.popUntil((route) => route.isFirst);
      await tester.pumpAndSettle();
    }
  });
}
