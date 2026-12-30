import 'package:contracts/contracts.dart';

import 'review_controller.dart';

/// Going through a shelf one image at a time.
///
/// Nothing moves here. An image for the bin is only ticked, and an image to
/// keep is only noted, until the person leaves. So every choice can be undone.
class SwipeSession {
  SwipeSession(this._review) : items = _review.undecided;

  final ReviewController _review;

  /// What was not decided yet when the person started.
  final List<Finding> items;

  /// One for each image seen so far. True is for the bin.
  final List<bool> _choices = <bool>[];

  int get place => _choices.length;
  bool get isOver => place == items.length;
  bool get canUndo => _choices.isNotEmpty;

  Finding? get current => isOver ? null : items[place];
  Finding? get next => place + 1 < items.length ? items[place + 1] : null;

  List<String> get keptIds => <String>[
    for (final (i, forBin) in _choices.indexed)
      if (!forBin) items[i].item.id,
  ];

  void choose({required bool forBin}) {
    final finding = current;
    if (finding == null) return;
    _choices.add(forBin);
    if (forBin) _review.setTicked(finding.item.id, true, swiped: true);
  }

  /// Takes back the last choice and says whether it was for the bin.
  bool undo() {
    final forBin = _choices.removeLast();
    if (forBin) _review.setTicked(items[place].item.id, false);
    return forBin;
  }
}
