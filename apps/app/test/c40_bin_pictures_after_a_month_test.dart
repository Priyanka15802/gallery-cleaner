// C40, finding 1 in docs/input/review_app_code.md. Copy to
// apps/app/test/c40_bin_pictures_after_a_month_test.dart and run with
// `flutter test test/c40_bin_pictures_after_a_month_test.dart` in apps/app.
//
// One image on a ticked shelf was deleted in another app while the shelf was
// open (WhatsApp's "Delete for everyone" or "Clear chat" can do that). Move
// sends it with the others, and the engine reports it as failed, without a no
// from the person. The app keeps it in its list of images "asked to move"
// (`asked_to_move`), and nothing ever takes it out again, because it is in
// neither the gallery nor the bin. From then on `BinLog.dropOldest` returns at
// once. So when the phone deletes the oldest images from its bin by itself,
// after 30 days, the app's list keeps them, matches the bin's count no more,
// and the Bin screen shows no pictures: the person can no longer pick one image
// to bring back, only all of them.
import 'dart:typed_data';

import 'package:app/l10n/app_text.dart';
import 'package:app/src/app.dart';
import 'package:app/src/pretend_gallery.dart';
import 'package:app/src/screens/review_screen.dart';
import 'package:app/src/state/bin_log.dart';
import 'package:app/src/state/phone_notes.dart';
import 'package:app/src/words.dart';
import 'package:contracts/contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

import 'support/move.dart';

/// The pretend engine, with images that leave the phone in other ways.
class _Phone extends PretendGallery {
  _Phone()
    : super(count: 300, tick: Duration.zero, startAccess: PhotoAccess.full);

  /// Deleted in another app. The engine cannot move them and says so.
  final Set<String> deletedElsewhere = <String>{};

  /// Deleted by the phone itself, 30 days after they went to its bin.
  final Set<String> expired = <String>{};

  @override
  Future<BinResult> moveToBin(List<String> ids) async {
    final result = await super.moveToBin(<String>[
      for (final id in ids)
        if (!deletedElsewhere.contains(id)) id,
    ]);
    return BinResult(
      changedIds: result.changedIds,
      failedIds: <String>[
        ...result.failedIds,
        for (final id in ids)
          if (deletedElsewhere.contains(id)) id,
      ],
      bytes: result.bytes,
      cancelledByPerson: result.cancelledByPerson,
    );
  }

  @override
  Future<BinState> binState() async {
    final state = await super.binState();
    return BinState(
      count: state.count - expired.length,
      bytes: state.bytes,
      canRestoreInApp: state.canRestoreInApp,
      canEmptyInApp: state.canEmptyInApp,
    );
  }

  @override
  Future<Uint8List?> thumbnail(String id, {int size = 256}) async {
    if (expired.contains(id) || deletedElsewhere.contains(id)) return null;
    return super.thumbnail(id, size: size);
  }
}

void main() {
  testWidgets('after the phone empties its oldest images by itself, the Bin '
      'still shows the pictures of the rest, also when one image of an '
      'earlier move had been deleted in another app', (tester) async {
    tester.view
      ..physicalSize = const Size(360, 740)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final text = await AppText.delegate.load(const Locale('en'));
    final phone = _Phone();
    final notes = MemoryNotes();
    await tester.pumpWidget(
      GalleryApp(
        engine: phone,
        store: FakeStore(start: ProStatus.pro),
        notes: notes,
        locale: const Locale('en'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(KitButton, text.welcomeButton));
    await tester.pumpAndSettle();

    // The person opens Good morning. Everything on it is ticked for them.
    final tile = find.widgetWithText(ShelfTile, text.shelf(Shelf.goodMorning));
    await tester.ensureVisible(tile);
    await tester.pumpAndSettle();
    await tester.tap(tile);
    await tester.pumpAndSettle();
    expect(find.byType(ReviewScreen), findsOneWidget);
    final ticked = <String>[
      for (final f in await phone.findings(Shelf.goodMorning, limit: 10000))
        if (f.tickedInAdvance) f.item.id,
    ];
    expect(ticked.length, greaterThan(3));

    // Meanwhile one of them is deleted in another app.
    phone.deletedElsewhere.add(ticked.last);

    // Move, and Move in the question.
    final move = moveButton(text);
    await tester.tap(move.last);
    await tester.pumpAndSettle();
    await tester.tap(move.last);
    await tester.pumpAndSettle();
    final moved = await BinLog(notes).ids();
    expect(moved.length, ticked.length - 1);

    // A month later the phone has deleted the two oldest from its bin.
    phone.expired.addAll(moved.take(2));
    final inBin = (await phone.binState()).count;
    expect(inBin, moved.length - 2);

    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    navigator.pushNamed('/bin').ignore();
    await tester.pumpAndSettle();

    expect(
      find.byType(ImageTile),
      findsWidgets,
      reason:
          'the bin holds $inBin of our images, but the Bin screen shows none '
          'of them, so no single image can be picked to bring back: the '
          'image deleted elsewhere stays "asked to move" for ever, and '
          'BinLog.dropOldest never forgets the two the phone deleted',
    );
  });
}
