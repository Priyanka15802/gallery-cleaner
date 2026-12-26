// Track C, task C26: A29 tried from outside. Each test here fails on main of
// 26 December 2026 (7508672) and passes once the way is closed. See
// docs/input/a29_outside.md. Copy it to
// packages/engine/test/safety/a29_outside_test.dart.

import 'package:contracts/contracts.dart';
import 'package:engine/src/guards/safety_facts.dart';
import 'package:engine/src/guards/safety_messages.g.dart';
import 'package:engine/src/guards/safety_reader.dart';
import 'package:engine/src/real_engine.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../scan/fake_phone.dart';

/// "Good afternoon" written across a photo of two people, as on the owner's
/// phone. Here it says good morning, because the rule book knows that best.
const String morning = 'Good Morning\nHave a nice day';

void main() {
  setUpAll(sqfliteFfiInit);

  // Two small faces, as in a photo of two people taken from a few steps away.
  final twoPeople = CloserLook(
    faces: <FaceBox>[
      FaceBox(left: 0.30, top: 0.30, right: 0.36, bottom: 0.38),
      FaceBox(left: 0.55, top: 0.30, right: 0.61, bottom: 0.38),
    ],
  );

  Future<Map<String, Finding>> found(RealEngine engine) async => {
    for (final shelf in Shelf.values)
      for (final finding in await engine.findings(shelf, limit: 10000))
        finding.item.id: finding,
  };

  /// Two other greetings, opened in between, so that the first copy is
  /// finished before the second one is opened (two images are open at once).
  Map<int, FakeImage> between() => {
    2: FakeImage(
      words: 'Good Night\nSweet dreams',
      pattern: 3,
      bytes: 11,
      addedAt: DateTime(2026, 6, 10, 9, 58),
    ),
    3: FakeImage(
      words: 'Good Night\nSleep well',
      pattern: 4,
      bytes: 12,
      addedAt: DateTime(2026, 6, 10, 9, 57),
    ),
  };

  // Finding 1 in a29_outside.md.
  test('on Android the careful look searches for faces at least as small as '
      'the quick one', () async {
    final asked = _AskedSafety();
    final reader = SafetyReader(asked);
    await reader.read('content://media/external/images/media/1');
    await reader.lookCloser('content://media/external/images/media/1');

    // ML Kit's smallest face is a share of the picture's width. The quick look
    // asks for 5 in 100 of 512 pixels. The careful look asks for 10 in 100 of
    // the whole picture, and of four parts that each show 6 tenths of it
    // (PART in SafetyReader.kt), so it finds no head narrower than 6 in 100 of
    // the longer side. Full-length photos of two people and group photos
    // have heads of 2 to 6 in 100. For them only the quick look, which misses
    // about 1 photo of people in 9 (A26), and the model for whole people are
    // left. If the fix makes the parts smaller in SafetyReader.kt instead,
    // compare 0.1 times their share here.
    expect(
      asked.closer,
      lessThanOrEqualTo(asked.quick!),
      reason:
          'A29 asked for "a smaller smallest face" in the second look; the '
          'careful look asks for ${asked.closer} of the width, the quick one '
          'for ${asked.quick}',
    );
  });

  // Finding 2 in a29_outside.md.
  test('a smaller copy of a photo of people is not ticked when the careful '
      'look found the people on the larger copy', () async {
    // The same photo of two people with a greeting written across, received
    // twice: once in HD and once at the usual size, recompressed. On the HD
    // copy the careful look sees the two of them. On the smaller copy neither
    // look does, which is what A29 says still happens to some photos.
    final phone = FakePhone({
      1: FakeImage(
        words: morning,
        pattern: 7,
        bytes: 900,
        width: 1600,
        addedAt: DateTime(2026, 6, 10, 9, 59),
      )..closer = twoPeople,
      ...between(),
      4: FakeImage(
        words: morning,
        pattern: 7,
        bytes: 300,
        width: 800,
        addedAt: DateTime(2026, 6, 10, 9, 56),
      ),
    });
    addTearDown(phone.throwAway);
    final engine = phone.engine();
    await engine.scan().drain<void>();
    final all = await found(engine);

    expect(all['1']!.shelf, Shelf.notSure, reason: 'the HD copy holds');
    expect(all['4']!.copyGroup, all['1']!.copyGroup, reason: 'one picture');
    expect(
      all['4']!.tickedInAdvance,
      isFalse,
      reason:
          'the engine knows that this picture shows two people, from its HD '
          'copy in the same group, and still ticks the smaller copy for its '
          'greeting: each image is judged on its own faces only',
    );
  });

  // Finding 3 in a29_outside.md.
  test('the same picture seen again still gets its own careful look when it '
      'is about to be judged', () async {
    // The smaller copy comes first: the careful look sees nobody on it, and it
    // is ticked. Then the HD copy of the same picture arrives, on which the
    // careful look would see the two people.
    final phone = FakePhone({
      1: FakeImage(
        words: morning,
        pattern: 7,
        bytes: 300,
        width: 800,
        addedAt: DateTime(2026, 6, 10, 9, 59),
      ),
      ...between(),
      4: FakeImage(
        words: morning,
        pattern: 7,
        bytes: 900,
        width: 1600,
        addedAt: DateTime(2026, 6, 10, 9, 56),
      )..closer = twoPeople,
    });
    addTearDown(phone.throwAway);
    final engine = phone.engine();
    await engine.scan().drain<void>();
    final all = await found(engine);

    expect(
      phone.closer,
      contains(4),
      reason:
          'the words of the smaller copy are used again, and with them its '
          '"nobody there": the HD copy is marked as looked at twice without '
          'any careful look of its own',
    );
    expect(
      all['4']!.shelf,
      Shelf.notSure,
      reason: 'a photo of two people with a greeting goes to Take a look',
    );
  });
}

/// Remembers what the engine asked the phone for.
class _AskedSafety extends SafetyApi {
  double? quick;
  double? closer;

  @override
  Future<SafetyRow?> inspect(
    String uri,
    int faceSide,
    double smallestFace,
    int previewSide,
  ) async {
    quick = smallestFace;
    return null;
  }

  @override
  Future<PeopleRow?> findPeople(
    String uri,
    int side,
    double smallestFace,
  ) async {
    closer = smallestFace;
    return PeopleRow(faces: <FaceBox>[], person: 0);
  }
}
