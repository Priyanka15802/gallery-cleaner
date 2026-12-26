// Track C, task C30, finding 1 in docs/input/safety3.md. Fails on main of
// 27 December 2026 (638f528). Copy it to
// apps/app/test/safety3_screenshot_brought_back_test.dart.
//
// A screenshot that the person brought back from the bin is one they want to
// keep: `BinLog.broughtBack` says "the app does not tick them any more", and
// on every shelf a button for many leaves them out (`_isPick` in
// lib/src/state/review_controller.dart:236-239). "Tick all" beside a year of
// screenshots (B43, `tickYear` and `_ofYear` in review_controller.dart:
// 218-232) leaves out only what is kept safe, so it ticks that screenshot
// again with all the others of its year. The question then says only "Move
// 30 images to the bin?", and the next Move sends it back.

import 'package:app/src/pretend_gallery.dart';
import 'package:app/src/state/bin_log.dart';
import 'package:app/src/state/phone_notes.dart';
import 'package:app/src/state/review_controller.dart';
import 'package:contracts/contracts.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Tick all on a year leaves out a screenshot that the person brought '
      'back from the bin', () async {
    final engine = PretendGallery(
      count: 300,
      startAccess: PhotoAccess.full,
      tick: Duration.zero,
    );
    await engine.scan().drain<void>();
    final all = await engine.screenshots(limit: 1000);
    expect(all, isNotEmpty);
    final wanted = all.first.item;

    // Moved with Move, and brought back from the Bin screen.
    final binLog = BinLog(MemoryNotes());
    await binLog.asking(<String>[wanted.id]);
    await binLog.answered(
      moved: (await engine.moveToBin(<String>[wanted.id])).changedIds,
      notMoved: const <String>[],
    );
    await binLog.restored(
      (await engine.restoreFromBin(<String>[wanted.id])).changedIds,
    );
    expect(await binLog.broughtBack(), contains(wanted.id));

    final review = ReviewController.screenshots(engine, engine, binLog: binLog);
    addTearDown(review.dispose);
    await review.load();
    final year = review.groups.singleWhere(
      (g) => g.year == wanted.addedAt.year,
    );
    expect(year.items.map((f) => f.item.id), contains(wanted.id));

    review.tickYear(year);

    expect(review.tickedCount, greaterThan(0));
    expect(
      review.isTicked(wanted.id),
      isFalse,
      reason: 'The person brought this screenshot back from the bin.',
    );
  });
}
