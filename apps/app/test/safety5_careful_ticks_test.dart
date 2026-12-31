import 'package:app/src/state/review_controller.dart';
import 'package:contracts/contracts.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/look_phone.dart';

/// B81, from finding 4 of `docs/input/safety5_track_c.md`: a tick from "Tick
/// all" on Take a look holds only as long as the careful look for people does.
void main() {
  Future<(LookPhone, ReviewController)> ticked({int? looked}) async {
    final phone = LookPhone(<Finding>[
      for (var i = 0; i < 6; i++)
        onTakeALook(i, 75, <Reason>[Reason.greetingText]),
    ])..looked.value = looked;
    final review = ReviewController(phone, Shelf.notSure);
    addTearDown(review.dispose);
    await review.load();
    await pumpEventQueue();
    review.tickWhole(review.groups.single);
    return (phone, review);
  }

  test('after the look is over, a changed image loses the tick', () async {
    final (phone, review) = await ticked();
    expect(review.isLooking, isFalse);
    expect(review.tickedCount, 6);
    // The person has looked at this one on its own.
    review
      ..toggle('look-4')
      ..toggle('look-4');

    // A search found both changed. They wait for the look again.
    phone.withSomebody.addAll(<String>['look-2', 'look-4']);
    await review.checkTicks();
    expect(review.isTicked('look-2'), isFalse);
    expect(review.isTicked('look-4'), isTrue, reason: 'ticked by hand');
    expect(review.tickedCount, 5);
    expect(review.countInOneTap(review.groups.single), 0);
    expect(phone.listeners, 0);

    // And once nobody was found again, one tap takes it, but nothing else does.
    phone.withSomebody.clear();
    await review.checkTicks();
    expect(review.tickedCount, 5);
    expect(review.countInOneTap(review.groups.single), 1);
  });

  test('also while the look goes on', () async {
    final (phone, review) = await ticked(looked: 4);
    expect(review.isLooking, isTrue);
    expect(review.tickedCount, 4);
    phone.withSomebody.add('look-1');
    phone.looked.value = 5;
    await pumpEventQueue();
    await review.checkTicks();
    expect(review.isTicked('look-1'), isFalse);
    expect(review.tickedCount, 3);
    expect(phone.listeners, 1, reason: 'the shelf still listens');
  });

  test('nothing changes when the look says the same', () async {
    final (_, review) = await ticked();
    await review.checkTicks();
    expect(review.tickedCount, 6);
  });
}
