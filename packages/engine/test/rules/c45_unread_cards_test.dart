import 'package:contracts/contracts.dart';
import 'package:engine/src/guards/image_look.dart';
import 'package:engine/src/guards/safety_facts.dart';
import 'package:engine/src/guards/safety_messages.g.dart';
import 'package:engine/src/rules/decision_rules.dart';
import 'package:flutter_test/flutter_test.dart';

import 'read_rule_book.dart';

/// C45: a drawn card from a chat, with nobody on it, that shows writing of
/// which fewer than two words were read, goes to Take a look, last, in a group
/// of its own. Before, it stood nowhere. It is never ticked, and nothing that
/// was ticked, protected or devotional moves.
void main() {
  final rules = DecisionRules(readRuleBook());

  Finding? decide(
    String text, {
    bool sees = true,
    bool hasUnread = true,
    MediaSource source = MediaSource.whatsapp,
    ImageLook look = const ImageLook(flatShare: 0.8),
    List<FaceBox> faces = const <FaceBox>[],
    bool? camera = false,
  }) => rules.decide(
    ImageFacts(
      item: MediaItem(
        id: 'one',
        source: source,
        bytes: 120000,
        width: 1080,
        height: 1080,
        addedAt: DateTime(2026, 11, 8, 9),
      ),
      text: text,
      safety: SafetyFacts(
        hasCameraDetails: camera,
        faces: faces,
        look: look,
        hasUnreadWords: hasUnread,
        seesUnreadWriting: sees,
        lookedTwice: true,
      ),
    ),
  );

  test('a card whose writing nobody could read goes to Take a look', () {
    // Tamil, Telugu: the readers give nothing, or one broken word.
    for (final text in <String>['', 'ꯁ', 'सूथ']) {
      final found = decide(text)!;
      expect(found.shelf, Shelf.notSure, reason: text);
      expect(found.confidence, DecisionRules.unreadCard, reason: text);
      expect(found.reasons, contains(Reason.designedCard), reason: text);
      expect(found.reasons, contains(Reason.receivedOnChat), reason: text);
      expect(found.tickedInAdvance, isFalse, reason: text);
    }
  });

  test('also on Android, where only the writing it saw is known', () {
    expect(decide('', hasUnread: false)!.shelf, Shelf.notSure);
  });

  test('stands below everything else on Take a look', () {
    final read = decide('Thank you all for coming', sees: false, hasUnread: false);
    expect(read!.shelf, Shelf.notSure);
    expect(read.confidence, greaterThan(DecisionRules.unreadCard));
  });

  test('a card on which no writing was seen stays nowhere', () {
    expect(decide('', sees: false, hasUnread: false), isNull);
  });

  test('a page, a photo, a face, the camera and other folders stay out', () {
    expect(
      decide('', look: const ImageLook(flatShare: 0.9, isPlainAndLight: true, isPage: true))
          ?.shelf,
      isNot(Shelf.notSure),
    );
    expect(decide('', look: const ImageLook(flatShare: 0.3)), isNull);
    expect(
      decide(
        '',
        faces: <FaceBox>[FaceBox(left: 0.4, top: 0.4, right: 0.5, bottom: 0.5)],
      )?.confidence,
      isNot(DecisionRules.unreadCard),
    );
    expect(decide('', camera: true)?.confidence, isNot(DecisionRules.unreadCard));
    expect(decide('', source: MediaSource.download), isNull);
  });
}
