import 'dart:typed_data';

import 'package:contracts/contracts.dart';
import 'package:engine/src/guards/image_look.dart';
import 'package:engine/src/guards/safety_facts.dart';
import 'package:engine/src/guards/safety_messages.g.dart';
import 'package:engine/src/rules/decision_rules.dart';
import 'package:engine/src/scan/designed_around.dart';
import 'package:flutter_test/flutter_test.dart';

import 'read_rule_book.dart';

/// C48: forwards with a person on them. A poster around somebody, from a chat,
/// whose words are a clear greeting, festival or saying, goes to Take a look,
/// and one that names faith to Devotional. It is never ticked. Everything else
/// with a face stays on Kept safe, as before. The words here are invented.
void main() {
  final rules = DecisionRules(readRuleBook());
  // As large as on a portrait: the image is safe without its words.
  final face = FaceBox(left: 0.3, top: 0.2, right: 0.7, bottom: 0.6);

  Finding? decide(
    String text, {
    bool poster = true,
    MediaSource source = MediaSource.whatsapp,
    bool? camera = false,
    DateTime? day,
  }) => rules.decide(
    ImageFacts(
      item: MediaItem(
        id: 'one',
        source: source,
        bytes: 200000,
        width: 1080,
        height: 1350,
        addedAt: day ?? DateTime(2026, 11, 8, 9),
      ),
      text: text,
      safety: SafetyFacts(
        hasCameraDetails: camera,
        faces: <FaceBox>[face],
        // A photo fills much of it, so it is not smooth as a whole.
        look: const ImageLook(flatShare: 0.45),
        lookedTwice: true,
        looksDesignedAround: poster,
      ),
    ),
  );

  group('a poster around somebody', () {
    for (final text in <String>[
      'Happy Diwali',
      'Wishing you a Happy Diwali\nMay this festival fill your home with light',
      'दीपावली की हार्दिक शुभकामनाएं',
      'Happy Diwali\nWith best wishes, Royal Hair Studio',
      'Good Morning Friends',
      'शुभ प्रभात',
      'Thought of the Day\nWorry less, walk more, laugh often',
    ]) {
      test('goes to Take a look, never ticked: $text', () {
        final found = decide(text)!;
        expect(found.shelf, Shelf.notSure);
        expect(found.tickedInAdvance, isFalse);
        expect(found.guards, isEmpty);
      });
    }

    test('goes to Devotional when its words name faith', () {
      for (final text in <String>[
        'Jai Mata Di\nHappy Navratri',
        'जय श्री राम\nसुप्रभात',
      ]) {
        final found = decide(text, day: DateTime(2026, 10, 12))!;
        expect(found.shelf, Shelf.devotional, reason: text);
        expect(found.tickedInAdvance, isFalse, reason: text);
      }
    });

    test('a word of a shop\'s notice keeps it safe, as on any card', () {
      expect(
        decide('Happy Diwali\nFrom all of us at Gupta General Stores')!.shelf,
        Shelf.protected,
      );
    });

    test('without the design around it stays on Kept safe, as before', () {
      final found = decide('Happy Diwali', poster: false)!;
      expect(found.shelf, Shelf.protected);
      expect(found.guards, contains(Guard.faceInPhoto));
    });

    test('from the camera, or not from a chat, stays on Kept safe', () {
      expect(decide('Happy Diwali', camera: true)!.shelf, Shelf.protected);
      expect(
        decide('Happy Diwali', source: MediaSource.download)!.shelf,
        Shelf.protected,
      );
    });
  });

  group('the person\'s own people stay on Kept safe', () {
    for (final text in <String>[
      'Happy Birthday Riya\nLove, Mummy and Papa',
      'Happy 25th Anniversary\nDadi and Didi\nLove, your children',
      'Shubh Vivah\nArjun weds Tanvi\nFriday, 5 March 2027, 7 pm\n'
          'Shanti Lawns, Nashik',
      'Happy Diwali\nfrom our family',
      'Happy Diwali\nLove, Riya and Nani',
      'Diwali night at Mausi\'s place, 2026',
      'Saraswati Vidya Mandir\nIdentity Card\nName: Riya Example\n'
          'Class: 5 B\nValid till: March 2027',
      'Miss you all',
    ]) {
      test(text.split('\n').first, () {
        final found = decide(text)!;
        expect(found.shelf, Shelf.protected, reason: text);
        expect(found.tickedInAdvance, isFalse, reason: text);
      });
    }
  });

  group('what is designed around the people', () {
    // 64 by 64, as the smallest preview that counts. [smooth] says where the
    // pixels are all alike; elsewhere they have grain, as in a photo.
    Uint8List preview(bool Function(int x, int y) smooth) {
      var seed = 7;
      int noise() => (seed = (seed * 1103515245 + 12345) & 0x7fffffff) % 200;
      final rgba = Uint8List(64 * 64 * 4);
      for (var y = 0; y < 64; y++) {
        for (var x = 0; x < 64; x++) {
          final at = (y * 64 + x) * 4;
          final v = smooth(x, y) ? 180 : 30 + noise();
          rgba
            ..[at] = v
            ..[at + 1] = v
            ..[at + 2] = v
            ..[at + 3] = 255;
        }
      }
      return rgba;
    }

    bool looks(bool Function(int x, int y) smooth) =>
        DesignedAround.looksSo(preview(smooth), width: 64, height: 64);

    test('a photo on a smooth card, with a band of words, is a design', () {
      expect(looks((x, y) => y >= 32 || x >= 48), isTrue);
    });

    test('a smooth sky along one edge is not', () {
      expect(looks((x, y) => y < 16), isFalse);
    });

    test('grain to every edge is a photo', () {
      expect(looks((x, y) => false), isFalse);
    });
  });
}
