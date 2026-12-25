// Track C, task C10, finding 2 in docs/input/safety.md. Fails on main of
// 25 December 2026.

import 'package:app/src/state/review_controller.dart';
import 'package:contracts/contracts.dart';
import 'package:flutter_test/flutter_test.dart';

/// A shelf of 1200 greetings, ticked in advance, where the third page of
/// results cannot be read.
class _ThirdPageFails extends FakeEngine {
  _ThirdPageFails() : super(tick: Duration.zero);

  @override
  Future<List<Finding>> findings(
    Shelf shelf, {
    int offset = 0,
    int limit = 120,
    String? festivalKey,
  }) async {
    if (offset >= 1000) throw Exception('the database did not answer');
    return <Finding>[
      for (var i = offset; i < offset + limit && i < 1200; i++)
        Finding(
          item: MediaItem(
            id: 'g$i',
            source: MediaSource.whatsapp,
            bytes: 50000,
            width: 1080,
            height: 1080,
            addedAt: DateTime(2026, 12, 1),
          ),
          shelf: Shelf.goodMorning,
          confidence: 95,
        ),
    ];
  }
}

void main() {
  test('nothing is ticked that the grid does not show', () async {
    final review = ReviewController(_ThirdPageFails(), Shelf.goodMorning);
    addTearDown(review.dispose);
    await review.load();

    expect(review.hasFailed, isTrue);
    expect(review.isLoading, isFalse, reason: 'so the Move button is on');
    final shown = <String>{
      for (final group in review.groups)
        for (final finding in group.items) finding.item.id,
    };
    expect(
      review.tickedIds.where((id) => !shown.contains(id)),
      isEmpty,
      reason:
          'these are counted in "Move N images?" and moved, but the '
          'person cannot see or untick them',
    );

    // "Untick all" on the only heading does not reach them either.
    for (final group in review.groups) {
      review.untickAll(group);
    }
    expect(review.tickedCount, 0);
  });
}
