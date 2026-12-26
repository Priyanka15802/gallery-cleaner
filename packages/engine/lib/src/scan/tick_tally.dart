import 'package:contracts/contracts.dart';

import '../rules/decision_rules.dart';
import '../rules/why_not.dart';

/// Counts why images were not ticked, for the speed run of the lab app. It
/// holds numbers only: no word, name, file or date of any image.
final class TickTally {
  int _listed = 0;
  int _seen = 0;
  int _withFaces = 0;
  int _notRead = 0;
  int _papers = 0;
  int _withWords = 0;
  int _withUnread = 0;
  int _wishes = 0;
  int _wishesTicked = 0;
  final Map<WordKind, int> _kinds = <WordKind, int>{};
  final Map<WhyNot, ({int all, int alone})> _reasons =
      <WhyNot, ({int all, int alone})>{};
  final Map<int, int> _missing = <int, int>{};
  final Map<String, ({int all, int notTicked})> _lengths =
      <String, ({int all, int notTicked})>{};

  static const Set<WordKind> _wishKinds = <WordKind>{
    WordKind.greeting,
    WordKind.festival,
    WordKind.birthday,
    WordKind.quote,
  };

  /// An image that nobody has opened yet, or a photo from the camera.
  void addUnseen() => _listed++;

  /// [facts] without words are those of a paper, whose words are not kept, or
  /// of an image that is safe without them. [paper] is what was seen on a paper
  /// before its words were dropped.
  void add(ImageFacts facts, Explanation explanation, {Explanation? paper}) {
    _listed++;
    _seen++;
    final safety = facts.safety!;
    if (safety.hasPeople || safety.guards.contains(Guard.faceInPhoto)) {
      _withFaces++;
    }
    final isPaper = safety.guards.any(DecisionRules.papers.contains);
    if (isPaper) {
      _papers++;
    } else if (facts.text == null) {
      _notRead++;
    }
    if (safety.hasUnreadWords) _withUnread++;
    final seen = isPaper ? paper ?? explanation : explanation;
    if (isPaper || seen.wordCount > 0) _withWords++;
    for (final kind in seen.kinds) {
      _kinds.update(kind, (n) => n + 1, ifAbsent: () => 1);
    }
    if (seen.kinds.any(_wishKinds.contains)) _addWish(seen);
  }

  void _addWish(Explanation seen) {
    _wishes++;
    if (seen.isTicked) _wishesTicked++;
    final length = switch (seen.wordCount) {
      <= 6 => 'up to 6 words',
      <= 12 => '7 to 12',
      <= 30 => '13 to 30',
      <= 60 => '31 to 60',
      _ => 'more',
    };
    final before = _lengths[length] ?? (all: 0, notTicked: 0);
    _lengths[length] = (
      all: before.all + 1,
      notTicked: before.notTicked + (seen.isTicked ? 0 : 1),
    );
    for (final reason in seen.reasons) {
      final before = _reasons[reason] ?? (all: 0, alone: 0);
      _reasons[reason] = (
        all: before.all + 1,
        alone: before.alone + (seen.reasons.length == 1 ? 1 : 0),
      );
    }
    if (seen.missingPoints > 0 && seen.reasons.every((r) => r.isAboutPoints)) {
      _missing.update(seen.missingPoints, (n) => n + 1, ifAbsent: () => 1);
    }
  }

  /// The table, with what is on each shelf from [shelves].
  String describe(List<ShelfSummary> shelves) {
    final reasons = _reasons.entries.toList()
      ..sort((a, b) => b.value.all.compareTo(a.value.all));
    final missing = _missing.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));
    return <String>[
      'Why images were not ticked:',
      '  Known so far: $_seen of $_listed, equal files included',
      '  With a face or a person: $_withFaces',
      '  Safe without reading their words: $_notRead',
      '  With words: $_withWords, $_papers of them papers',
      if (_withUnread > 0) '  With words that could not be read: $_withUnread',
      for (final kind in WordKind.values)
        '  With ${kind.label}: ${_kinds[kind] ?? 0}',
      'Greetings, festivals, birthdays and quotes: $_wishes, '
          '$_wishesTicked of them ticked',
      for (final length in const <String>[
        'up to 6 words',
        '7 to 12',
        '13 to 30',
        '31 to 60',
        'more',
      ])
        if (_lengths[length] case (:final all, :final notTicked))
          '  $length: $all, $notTicked not ticked',
      'Not ticked because of (one image can have several):',
      for (final MapEntry(key: reason, value: (:all, :alone)) in reasons)
        '  ${reason.label}: $all, for $alone the only reason',
      if (missing.isNotEmpty)
        'Where only points were missing: '
            '${missing.map((e) => '${e.value} times ${e.key}').join(', ')}',
      'On the shelves:',
      for (final shelf in shelves)
        '  ${shelf.shelf.name}: ${shelf.tickedCount} ticked, '
            '${shelf.count - shelf.tickedCount} not',
    ].join('\n');
  }
}
