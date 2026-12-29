import 'package:app/src/state/review_controller.dart';
import 'package:contracts/contracts.dart';
import 'package:flutter_test/flutter_test.dart';

/// C45: on Take a look, the cards from chats whose writing nobody could read
/// stand last, in a group of their own, with no button for many. The engine
/// gives them a confidence of 30 and no reason from their words.
void main() {
  Finding finding(String id, int confidence, List<Reason> reasons) => Finding(
    item: MediaItem(
      id: id,
      source: MediaSource.whatsapp,
      bytes: 100000,
      width: 1080,
      height: 1080,
      addedAt: DateTime(2026, 11, 8),
    ),
    shelf: Shelf.notSure,
    confidence: confidence,
    reasons: reasons,
  );

  final read = finding('read', 50, <Reason>[
    Reason.receivedOnChat,
    Reason.greetingText,
    Reason.designedCard,
  ]);
  final someWords = finding('words', 40, <Reason>[
    Reason.receivedOnChat,
    Reason.designedCard,
  ]);
  final unread = finding('unread', 30, <Reason>[
    Reason.receivedOnChat,
    Reason.designedCard,
  ]);

  test('only a card whose writing nobody could read is one', () {
    expect(ReviewController.isUnreadCard(unread), isTrue);
    expect(ReviewController.isUnreadCard(read), isFalse);
    expect(ReviewController.isUnreadCard(someWords), isFalse);
  });

  test('they stand last, in a group of their own', () async {
    final engine = _Engine(<Finding>[unread, read, someWords]);
    final review = ReviewController(engine, Shelf.notSure);
    addTearDown(review.dispose);
    await review.load();
    expect(review.groups, hasLength(2));
    expect(review.groups.first.isUnread, isFalse);
    expect(
      review.groups.first.items.map((f) => f.item.id),
      unorderedEquals(<String>['read', 'words']),
    );
    expect(review.groups.last.isUnread, isTrue);
    expect(review.groups.last.items.single.item.id, 'unread');
  });

  test('without them, Take a look is one group as before', () async {
    final engine = _Engine(<Finding>[read, someWords]);
    final review = ReviewController(engine, Shelf.notSure);
    addTearDown(review.dispose);
    await review.load();
    expect(review.groups, hasLength(1));
    expect(review.groups.single.isUnread, isFalse);
  });

  test('none of them is ticked', () async {
    final engine = _Engine(<Finding>[unread]);
    final review = ReviewController(engine, Shelf.notSure);
    addTearDown(review.dispose);
    await review.load();
    expect(review.tickedIds, isEmpty);
  });
}

class _Engine extends FakeEngine {
  _Engine(this.take) : super(count: 0, tick: Duration.zero);

  final List<Finding> take;

  @override
  Future<List<Finding>> findings(
    Shelf shelf, {
    int offset = 0,
    int limit = 120,
    String? festivalKey,
  }) async =>
      shelf == Shelf.notSure
      ? take.skip(offset).take(limit).toList()
      : const <Finding>[];
}
