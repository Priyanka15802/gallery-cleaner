import 'package:contracts/contracts.dart';
import 'package:engine/src/guards/image_look.dart';
import 'package:engine/src/guards/safety_facts.dart';
import 'package:engine/src/guards/safety_messages.g.dart';
import 'package:engine/src/rules/decision_rules.dart';
import 'package:flutter_test/flutter_test.dart';

import 'read_rule_book.dart';

void main() {
  final rules = DecisionRules(readRuleBook());

  Finding? decide(
    String? text, {
    MediaSource source = MediaSource.whatsapp,
    double? designed = 1,
    bool? camera = false,
    RepeatFacts? repeat,
    List<Guard> guards = const <Guard>[],
    bool unread = false,
    bool looksKept = false,
    SafetyFacts? safety,
  }) => rules.decide(
    ImageFacts(
      item: MediaItem(
        id: 'one',
        source: source,
        bytes: 1000,
        width: 100,
        height: 100,
        addedAt: DateTime(2026, 11, 8, 9),
      ),
      text: text,
      designed: designed,
      repeat: repeat,
      safety:
          safety ??
          SafetyFacts(
            guards: guards,
            hasCameraDetails: camera,
            hasUnreadWords: unread,
            lookedTwice: true,
          ),
      looksKept: looksKept,
    ),
  );

  const extra = RepeatFacts(group: 'g', sameBytes: true);
  const best = RepeatFacts(group: 'g', isBest: true, sameBytes: true);
  const near = RepeatFacts(
    group: 'g',
    bestText: 'Lake view point one',
    bestWasLookedAt: true,
  );

  group('an image that looks like a kept one', () {
    test('is not suggested, whatever it says', () {
      for (final text in <String>['Good Morning', 'Jai Shri Ram']) {
        final found = decide(text, looksKept: true)!;
        expect(found.shelf, Shelf.protected, reason: text);
        expect(found.guards, <Guard>[Guard.keptByUser]);
      }
    });

    test('stands beside its copies, unticked, when it is the best one', () {
      for (final text in <String>['Good Morning', 'Hello there']) {
        final found = decide(text, repeat: best, looksKept: true)!;
        expect(found.shelf, Shelf.copies, reason: text);
        expect(found.isBestCopy, isTrue);
        expect(found.guards, isEmpty);
        expect(found.tickedInAdvance, isFalse);
      }
    });

    test('is a copy when it is an extra file with the same bytes', () {
      final found = decide('Good Morning', repeat: extra, looksKept: true)!;
      expect(found.shelf, Shelf.copies);
      expect(found.tickedInAdvance, isTrue);
    });

    test('is a copy when it is a resized one', () {
      const sameWords = RepeatFacts(
        group: 'g',
        bestText: 'Good Morning Friends',
        bestWasLookedAt: true,
      );
      final found = decide(
        'Good Morning Friends',
        repeat: sameWords,
        looksKept: true,
      )!;
      expect(found.shelf, Shelf.copies);
      expect(found.tickedInAdvance, isTrue);
    });

    test('is not ticked as a resized copy when it says something else', () {
      final found = decide('Good Morning', repeat: near, looksKept: true)!;
      expect(found.shelf, Shelf.copies);
      expect(found.tickedInAdvance, isFalse);
    });

    test('is never offered as a copy when it is devotional', () {
      for (final repeat in <RepeatFacts>[best, extra, near]) {
        final found = decide('Jai Shri Ram', repeat: repeat, looksKept: true)!;
        expect(found.shelf, Shelf.protected);
      }
    });

    test('keeps its own guard', () {
      final found = decide(
        'Good Morning',
        guards: <Guard>[Guard.favourite],
        looksKept: true,
      )!;
      expect(found.guards, <Guard>[Guard.favourite]);
    });
  });

  group('a guard always wins', () {
    for (final guard in Guard.values) {
      for (final text in <String>['Good Morning', 'Happy Diwali', '']) {
        test('${guard.name} over "$text"', () {
          final found = decide(text, guards: <Guard>[guard], repeat: extra)!;
          expect(found.shelf, Shelf.protected);
          expect(found.guards, contains(guard));
          expect(found.tickedInAdvance, isFalse);
        });
      }
    }

    test('a photo that is safe without its words is safe with any', () {
      final face = FaceBox(left: 0.2, top: 0.2, right: 0.7, bottom: 0.7);
      final small = FaceBox(left: 0.2, top: 0.2, right: 0.3, bottom: 0.3);
      const smooth = ImageLook(flatShare: 0.9);
      const grainy = ImageLook(flatShare: 0.3);
      for (final safety in <SafetyFacts>[
        const SafetyFacts(hasCameraDetails: true),
        SafetyFacts(faces: <FaceBox>[face], look: smooth),
        SafetyFacts(faces: <FaceBox>[small], look: grainy),
        SafetyFacts(faces: <FaceBox>[small, small, small], look: smooth),
      ]) {
        expect(safety.isSafeWithoutWords, isTrue);
        for (final text in <String?>[
          null,
          'Good Morning',
          'Happy Diwali',
          'Happy Birthday',
          'Jai Shri Ram',
        ]) {
          final found = decide(text, safety: safety)!;
          expect(found.shelf, Shelf.protected, reason: text);
          expect(found.tickedInAdvance, isFalse);
        }
      }
      expect(
        SafetyFacts(faces: <FaceBox>[small], look: smooth).isSafeWithoutWords,
        isFalse,
        reason: 'it may be a greeting card with a small face',
      );
    });

    test('camera details are enough, wherever the photo came from', () {
      final found = decide('Good Morning', camera: true)!;
      expect(found.guards, <Guard>[Guard.takenWithCamera]);
    });

    test('a copy of a bill is protected', () {
      final found = decide('Tax Invoice Total 200', repeat: extra)!;
      expect(found.guards, <Guard>[Guard.bill]);
      expect(found.tickedInAdvance, isFalse);
    });
  });

  group('repeats', () {
    test('an exact copy is ticked, the best one is not', () {
      expect(decide('', designed: 0, repeat: extra)!.shelf, Shelf.copies);
      expect(decide('', designed: 0, repeat: extra)!.tickedInAdvance, isTrue);
      final kept = decide('', designed: 0, repeat: best)!;
      expect(kept.shelf, Shelf.copies);
      expect(kept.isBestCopy, isTrue);
      expect(kept.tickedInAdvance, isFalse);
    });

    test('nothing is ticked before the text was read', () {
      final found = decide(null, repeat: extra)!;
      expect(found.shelf, Shelf.copies);
      expect(found.tickedInAdvance, isFalse);
    });

    test('a near copy waits for a look at the copy that stays', () {
      const unseen = RepeatFacts(group: 'g', bestText: 'Lake view point one');
      for (final text in ['Lake view point one', 'Good Morning']) {
        expect(decide(text, repeat: unseen)!.tickedInAdvance, isFalse);
        expect(decide(text, repeat: near)!.tickedInAdvance, isTrue);
      }
    });

    test('a near copy needs the same text', () {
      expect(decide('', designed: 0, repeat: near)!.tickedInAdvance, isFalse);
      final other = decide('Lake view point two', designed: 0, repeat: near)!;
      expect(other.tickedInAdvance, isFalse);
      final same = decide('Lake view point one', designed: 0, repeat: near)!;
      expect(same.shelf, Shelf.copies);
      expect(same.tickedInAdvance, isTrue);
    });

    test('one copy of a greeting stays, as the contract promises', () {
      final other = decide('Good Morning', repeat: extra)!;
      expect(other.shelf, Shelf.goodMorning);
      expect(other.reasons, contains(Reason.sameImageAgain));
      expect(other.tickedInAdvance, isTrue);
      final kept = decide('Good Morning', repeat: best)!;
      expect(kept.shelf, Shelf.goodMorning);
      expect(kept.tickedInAdvance, isFalse);
    });

    test('a copy of a devotional image stays devotional', () {
      final found = decide('Jai Shri Ram', repeat: extra)!;
      expect(found.shelf, Shelf.devotional);
      expect(found.tickedInAdvance, isFalse);
    });

    test('a copy of an invitation is not ticked', () {
      final found = decide('Rohan weds Neha', repeat: extra)!;
      expect(found.shelf, Shelf.notSure);
      expect(found.tickedInAdvance, isFalse);
    });
  });

  test('a plain saying on a card is ticked, but one that names somebody or '
      'trails off is only gathered', () {
    final found = decide('Trust your heart and never lose hope in life')!;
    expect(found.shelf, Shelf.quotes);
    expect(found.tickedInAdvance, isTrue);
    for (final text in <String>[
      'Trust your heart and never lose hope in life, Riya',
      'Trust your heart and never lose hope...',
    ]) {
      final gathered = decide(text)!;
      expect(gathered.shelf, Shelf.quotes, reason: text);
      expect(gathered.tickedInAdvance, isFalse, reason: text);
    }
  });

  test('a long letter that begins with a greeting is not ticked', () {
    final found = decide('Good morning ${'this is a good day for you ' * 10}')!;
    expect(found.shelf, Shelf.notSure);
  });

  test('nothing with words that could not be read is ticked', () {
    for (final (text, repeat) in <(String, RepeatFacts?)>[
      ('Good Morning', null),
      ('Good Morning', extra),
      ('', extra),
    ]) {
      expect(decide(text, repeat: repeat)!.tickedInAdvance, isTrue);
      final found = decide(text, repeat: repeat, unread: true)!;
      expect(found.tickedInAdvance, isFalse, reason: '"$text"');
    }
  });

  test('the reasons say why', () {
    expect(decide('Happy Diwali')!.reasons, <Reason>[
      Reason.receivedOnChat,
      Reason.festivalText,
      Reason.designedCard,
      Reason.noCameraDetails,
    ]);
  });
}
