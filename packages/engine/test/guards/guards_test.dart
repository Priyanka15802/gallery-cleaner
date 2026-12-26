import 'package:contracts/contracts.dart';
import 'package:engine/src/guards/image_look.dart';
import 'package:engine/src/guards/safety_facts.dart';
import 'package:engine/src/guards/safety_messages.g.dart';
import 'package:engine/src/guards/safety_reader.dart';
import 'package:engine/src/rules/decision_rules.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../rules/read_rule_book.dart';

void main() {
  final rules = DecisionRules(readRuleBook());
  const smooth = ImageLook(flatShare: 0.8);
  const textured = ImageLook(flatShare: 0.4);
  const page = ImageLook(flatShare: 0.8, isPage: true);
  final small = FaceBox(left: 0.7, top: 0.7, right: 0.9, bottom: 0.9);
  final large = FaceBox(left: 0.2, top: 0.2, right: 0.6, bottom: 0.7);

  Finding? decide(
    String text,
    SafetyFacts? safety, {
    MediaSource source = MediaSource.whatsapp,
    bool isCopy = false,
  }) => rules.decide(
    ImageFacts(
      item: MediaItem(
        id: 'one',
        source: source,
        bytes: 1000,
        width: 1080,
        height: 1080,
        addedAt: DateTime(2026, 11, 8, 9),
      ),
      text: text,
      safety: safety,
      repeat: isCopy ? const RepeatFacts(group: 'g', sameBytes: true) : null,
    ),
  );

  group('faces', () {
    SafetyFacts faces(
      List<FaceBox> faces, {
      ImageLook look = smooth,
      bool camera = false,
    }) => SafetyFacts(
      faces: faces,
      look: look,
      hasCameraDetails: camera,
      lookedTwice: true,
    );

    test('a small face on a greeting is for the person to decide', () {
      final tiny = FaceBox(left: 0.7, top: 0.7, right: 0.72, bottom: 0.72);
      for (final text in <String>[
        'Good Morning',
        'Good Afternoon',
        'Happy Diwali',
        'Happy Birthday',
      ]) {
        for (final seen in <List<FaceBox>>[
          <FaceBox>[tiny],
          <FaceBox>[small, small],
        ]) {
          for (final isCopy in <bool>[true, false]) {
            final found = decide(text, faces(seen), isCopy: isCopy)!;
            expect(found.guards, isEmpty, reason: text);
            expect(found.shelf, Shelf.notSure, reason: text);
            expect(found.tickedInAdvance, isFalse, reason: text);
          }
        }
      }
    });

    test('somebody without a face is too, also on a copy without words', () {
      const back = SafetyFacts(
        look: smooth,
        showsPerson: true,
        lookedTwice: true,
      );
      for (final (text, isCopy) in <(String, bool)>[
        ('Good Morning', false),
        ('Good Morning', true),
        ('', true),
        ('Meeting at 5 pm', true),
      ]) {
        final found = decide(text, back, isCopy: isCopy)!;
        expect(found.shelf, Shelf.notSure, reason: text);
        expect(found.tickedInAdvance, isFalse, reason: text);
      }
    });

    test('one quick look is not enough for a tick', () {
      const once = SafetyFacts(look: smooth);
      for (final isCopy in <bool>[true, false]) {
        expect(
          decide('Good Morning', once, isCopy: isCopy)!.tickedInAdvance,
          isFalse,
        );
        final twice = once.after(const CloserLook());
        expect(
          decide('Good Morning', twice, isCopy: isCopy)!.tickedInAdvance,
          isTrue,
        );
      }
    });

    test('the second look never takes away a face that the first saw', () {
      final facts = SafetyFacts(faces: <FaceBox>[small], look: smooth);
      expect(facts.after(const CloserLook()).faces, <FaceBox>[small]);
      expect(facts.after(const CloserLook()).hasPeople, isTrue);
    });

    test('nor on a card of faith, which is still never ticked', () {
      final found = decide('Jai Shri Ram', faces(<FaceBox>[small]))!;
      expect(found.shelf, Shelf.devotional);
      expect(found.tickedInAdvance, isFalse);
    });

    final photos = <String, (String, SafetyFacts)>{
      'without words': ('', faces(<FaceBox>[small])),
      'with words that are no greeting': (
        'Lake view point',
        faces(<FaceBox>[small]),
      ),
      'a portrait with a greeting on it': (
        'Good Morning',
        faces(<FaceBox>[large]),
      ),
      'a group in front of a banner': (
        'Happy Diwali',
        faces(<FaceBox>[small, small, small]),
      ),
      'a greeting on a wall in a real photo': (
        'Good Morning',
        faces(<FaceBox>[small], look: textured),
      ),
      'camera details': ('Good Morning', faces(<FaceBox>[small], camera: true)),
      'a birthday card with a name': (
        'Happy Birthday Rohan',
        faces(<FaceBox>[small]),
      ),
      'an invitation': ('Rohan weds Neha', faces(<FaceBox>[small])),
    };
    for (final MapEntry(key: name, value: (text, safety)) in photos.entries) {
      test('$name is protected, even as an exact copy', () {
        final found = decide(text, safety, isCopy: true)!;
        expect(found.shelf, Shelf.protected);
        expect(found.guards, contains(Guard.faceInPhoto));
        expect(found.tickedInAdvance, isFalse);
      });
    }
  });

  group('a page of small print', () {
    const safety = SafetyFacts(look: page, lookedTwice: true);

    test('is protected when its words could not be read', () {
      expect(decide('', safety, isCopy: true)!.guards, <Guard>[Guard.document]);
    });

    test('is protected even if it greets', () {
      final found = decide('Good morning parents', safety)!;
      expect(found.guards, <Guard>[Guard.document]);
    });

    test('is named by its words when they are clear', () {
      final found = decide('Tax Invoice Total 200', safety)!;
      expect(found.guards, <Guard>[Guard.bill]);
    });

    test('is nothing special on a screenshot', () {
      expect(decide('', safety, source: MediaSource.screenshot), isNull);
    });
  });

  group('without a measure of its own', () {
    const smoothLook = SafetyFacts(look: smooth, lookedTwice: true);

    test('a smooth image with words is a card', () {
      final found = decide('Good Morning', smoothLook)!;
      expect(found.reasons, contains(Reason.designedCard));
      final saved = decide(
        'Good Morning',
        smoothLook,
        source: MediaSource.download,
      )!;
      expect(saved.tickedInAdvance, isTrue);
    });

    test('a smooth image without words, or a textured one, is not', () {
      expect(decide('', smoothLook), isNull);
      final found = decide(
        'Good Morning',
        const SafetyFacts(look: textured, lookedTwice: true),
        source: MediaSource.download,
      )!;
      expect(found.reasons, isNot(contains(Reason.designedCard)));
      expect(found.tickedInAdvance, isFalse);
    });
  });

  test('a copy of a plain light image without words is not ticked', () {
    const card = ImageLook(flatShare: 0.8, isPlainAndLight: true);
    final found = decide(
      '',
      const SafetyFacts(look: card, lookedTwice: true),
      isCopy: true,
    )!;
    expect(found.shelf, Shelf.copies);
    expect(found.tickedInAdvance, isFalse);
  });

  test('nothing is ticked before anyone looked for guards', () {
    for (final isCopy in <bool>[true, false]) {
      final found = decide('Good Morning', null, isCopy: isCopy)!;
      expect(found.shelf, Shelf.goodMorning);
      expect(found.tickedInAdvance, isFalse);
    }
  });

  group("the phone's answer", () {
    SafetyRow row({
      bool favourite = false,
      String? make,
      String? model,
      bool exposure = false,
    }) => SafetyRow(
      isFavourite: favourite,
      cameraMake: make,
      cameraModel: model,
      hasExposure: exposure,
      faces: <FaceBox>[],
      previewWidth: 64,
      previewHeight: 64,
      previewRgba: Uint8List(64 * 64 * 4),
    );
    Finding decideRow(SafetyRow row, {bool kept = false}) => decide(
      'Good Morning',
      SafetyFacts.fromPhone(row, keptByPerson: kept).after(const CloserLook()),
    )!;

    test('without any sign, a greeting is ticked', () {
      expect(decideRow(row()).tickedInAdvance, isTrue);
      expect(decideRow(row(make: ' ')).tickedInAdvance, isTrue);
    });

    test('every sign is a guard', () {
      expect(decideRow(row(favourite: true)).guards, <Guard>[Guard.favourite]);
      expect(decideRow(row(), kept: true).guards, <Guard>[Guard.keptByUser]);
      for (final camera in <SafetyRow>[
        row(make: 'Xiaomi'),
        row(model: 'Pixel 9'),
        row(exposure: true),
      ]) {
        expect(decideRow(camera).guards, <Guard>[Guard.takenWithCamera]);
      }
    });

    test('somebody without a face counts from a quarter on', () async {
      for (final (person, shows) in <(double, bool)>[
        (0.1, false),
        (0.25, true),
        (0.9, true),
      ]) {
        final look = await SafetyReader(_Phone('', person: person))
            .lookCloser('content://1');
        expect(look!.showsPerson, shows, reason: '$person');
      }
    });

    test('on a part of the image it takes more', () async {
      for (final (inPart, shows) in <(double, bool)>[
        (0.3, false),
        (0.4, true),
      ]) {
        final look = await SafetyReader(_Phone('', person: 0.1, inPart: inPart))
            .lookCloser('content://1');
        expect(look!.showsPerson, shows, reason: '$inPart');
      }
    });

    test('a second look that fails is not "nobody there"', () async {
      final reader = SafetyReader(_Phone('damaged'));
      expect(await reader.lookCloser('content://1'), isNull);
    });

    test('an image that cannot be looked at gives nothing', () async {
      expect(await SafetyReader(_Phone('damaged')).read('content://1'), isNull);
    });

    test('a missing bridge is not hidden', () async {
      await expectLater(
        SafetyReader(_Phone('channel-error')).read('content://1'),
        throwsA(isA<PlatformException>()),
      );
    });
  });
}

class _Phone extends SafetyApi {
  _Phone(this.error, {this.person, this.inPart = 0});

  final String error;

  /// Null when the second look fails too.
  final double? person;
  final double inPart;

  @override
  Future<PeopleRow?> findPeople(
    String uri,
    int side,
    double smallestFace,
    double facePart,
    double personPart,
  ) async => person == null
      ? throw PlatformException(code: error)
      : PeopleRow(faces: <FaceBox>[], person: person!, personInPart: inPart);

  @override
  Future<SafetyRow?> inspect(
    String uri,
    int faceSide,
    double smallestFace,
    int previewSide,
  ) => throw PlatformException(code: error);
}
