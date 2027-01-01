import 'package:app/l10n/app_text.dart';
import 'package:app/src/words.dart';
import 'package:app/src/state/one_move.dart';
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

/// How many words each state of Your forwards and of Done has in English since
/// B60 took away what nobody needs there. When one needs more, take others
/// away, or say why in docs/DECISIONS_B.md.
const Map<String, int> _words = <String, int>{
  'scan_start': 117,
  'scan': 117,
  'scan_behind': 118,
  'scan_warm': 119,
  'scan_battery': 118,
  'scan_notice': 116,
  'scan_notice_blocked': 116,
  'scan_stopped': 121,
  // Two headings and two lines more once the search is over (B78).
  'scan_over': 152,
  'scan_after_first': 106,
  'scan_few': 95,
  'scan_failed': 23,
  // The card says how it goes on after the first clean (B77).
  'done': 53,
  'done_early': 53,
  'videos_done': 33,
  // The row for news, tips and messages (C51) adds six words, with its size.
  'nothing_found': 38,
  'nothing_in_some': 43,
  'shelves': 145,
  'year_line': 145,
  'done_kept': 53,
  'done_rating': 44,
  // The way to those of the same kind. "Share a card" and an own photo stand
  // back for it (B83).
  'done_more': 45,
  'done_more_pro': 63,
  // Back a day later, with what is new.
  'shelves_news': 156,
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

  testWidgets('no state has more words than it needs', (tester) async {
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
      'pro': find.text(text.doneProTitle(text.number(OneMove.free))),
      'rating': find.byType(RatingCard),
      'photo': find.byType(KeptPhotoCard),
    };
    for (final only in <String?>['pro', 'rating', 'photo', null]) {
      final navigator = tester.state<NavigatorState>(find.byType(Navigator));
      // As an open shelf does it.
      await AppScope.of(navigator.context).keptPhoto.prepare();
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
      // It stands back for a card that asks for something.
      final share = find.widgetWithText(KitButton, text.shareOffer);
      if (only == 'pro' || only == 'rating') {
        expect(share, findsNothing);
      } else {
        final KitButton(:kind, :wide) = tester.widget(share);
        expect((kind, wide), (KitButtonKind.quiet, false));
      }
      navigator.popUntil((route) => route.isFirst);
      await tester.pumpAndSettle();
    }
  });
}
