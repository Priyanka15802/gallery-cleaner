import 'package:contracts/contracts.dart';
import 'package:engine/src/guards/image_look.dart';
import 'package:engine/src/guards/safety_facts.dart';
import 'package:engine/src/guards/safety_messages.g.dart';
import 'package:engine/src/rules/decision_rules.dart';
import 'package:engine/src/rules/why_not.dart';
import 'package:flutter_test/flutter_test.dart';

import 'read_rule_book.dart';

const ImageLook _smooth = ImageLook(flatShare: 0.8);

void main() {
  final rules = DecisionRules(readRuleBook());

  Explanation explain(
    String text, {
    MediaSource source = MediaSource.whatsapp,
    SafetyFacts safety = const SafetyFacts(
      hasCameraDetails: false,
      lookedTwice: true,
      look: _smooth,
    ),
    RepeatFacts? repeat,
    bool wasBroughtBack = false,
  }) => rules.explain(
    ImageFacts(
      item: MediaItem(
        id: '1',
        source: source,
        bytes: 1,
        width: 1000,
        height: 1000,
        addedAt: DateTime(2026, 6, 10, 9),
      ),
      text: text,
      safety: safety,
      repeat: repeat,
      wasBroughtBack: wasBroughtBack,
    ),
  );

  test('a ticked greeting needs no reason', () {
    final seen = explain('Good Morning, have a nice day');
    expect(seen.isTicked, isTrue);
    expect(seen.kinds, {WordKind.greeting});
    expect(seen.reasons, isEmpty);
    expect(seen.missingPoints, 0);
    expect(seen.wordCount, 6);
  });

  test('an image without such words needs none either', () {
    final seen = explain('Blue chair');
    expect(seen.kinds, isEmpty);
    expect(seen.reasons, isEmpty);
  });

  test('each reason is named', () {
    final face = FaceBox(left: 0.4, top: 0.4, right: 0.5, bottom: 0.5);
    final answers = <WhyNot, Explanation>{
      WhyNot.face: explain(
        'Good Morning',
        safety: SafetyFacts(
          faces: <FaceBox>[face],
          lookedTwice: true,
          look: _smooth,
        ),
      ),
      WhyNot.paper: explain('Good Morning. Tax Invoice GSTIN'),
      WhyNot.camera: explain('Good Morning', source: MediaSource.camera),
      WhyNot.chosen: explain('Good Morning', wasBroughtBack: true),
      WhyNot.faith: explain('Good Morning Jai Shri Ram'),
      WhyNot.message: explain('Good Morning, see you at 5 pm'),
      WhyNot.name: explain('Happy Birthday Rohan'),
      WhyNot.unread: explain(
        'Good Morning',
        safety: const SafetyFacts(
          lookedTwice: true,
          look: _smooth,
          hasUnreadWords: true,
        ),
      ),
      WhyNot.screenshot: explain(
        'Good Morning',
        source: MediaSource.screenshot,
      ),
      WhyNot.unfamiliar: explain('Good Morning zorp blick frund'),
      WhyNot.tooMany: explain('Good Morning ${'love ' * 70}'),
      WhyNot.tooFew: explain(
        'Good Morning',
        source: MediaSource.other,
        safety: const SafetyFacts(lookedTwice: true),
      ),
      WhyNot.staying: explain(
        'Good Morning',
        repeat: const RepeatFacts(group: '1', isBest: true),
      ),
      WhyNot.secondLook: explain(
        'Good Morning',
        safety: const SafetyFacts(look: _smooth),
      ),
    };
    for (final MapEntry(key: reason, value: seen) in answers.entries) {
      expect(seen.isTicked, isFalse, reason: reason.name);
      expect(seen.reasons, contains(reason), reason: reason.name);
    }
  });

  test('it says how many points were missing', () {
    // 70 for the greeting, 15 for the chat, 10 for the card, 5 for no camera.
    final strange = explain('Good Morning zorp blick frund');
    expect(strange.reasons, {WhyNot.unfamiliar});
    expect(strange.missingPoints, 15);
    // Known words alone would not have been enough here.
    final both = explain(
      'Good Morning zorp blick frund',
      source: MediaSource.other,
      safety: const SafetyFacts(lookedTwice: true),
    );
    expect(both.reasons, {WhyNot.unfamiliar, WhyNot.tooFew});
    expect(both.missingPoints, 45);
  });
}
