import 'dart:math' as math;
import 'dart:typed_data';

import 'package:contracts/contracts.dart';
import 'package:engine/src/repeats/find_repeats.dart';
import 'package:engine/src/repeats/image_fingerprint.dart';
import 'package:flutter_test/flutter_test.dart';

MediaItem item(
  String id, {
  int bytes = 1000,
  int side = 1000,
  int day = 1,
  MediaSource source = MediaSource.whatsapp,
  bool isVideo = false,
}) => MediaItem(
  id: id,
  source: source,
  bytes: bytes,
  width: side,
  height: side,
  addedAt: DateTime(2026, 12, day),
  isVideo: isVideo,
);

ImageFingerprint look(int hash, {int colour = 100, double aspectRatio = 1}) =>
    ImageFingerprint(
      hash: hash,
      colours: Uint8List(1728)..fillRange(0, 1728, colour),
      aspectRatio: aspectRatio,
    );

/// Groups as `best = exact copies ~ near-copies`, easy to compare.
List<String> words(List<RepeatGroup> groups) => <String>[
  for (final g in groups)
    '${g.best.id} = ${g.exactCopies.map((i) => i.id).join(' ')}'
        ' ~ ${g.nearCopies.map((i) => i.id).join(' ')}',
];

void main() {
  Future<List<RepeatGroup>> find(
    List<MediaItem> items, {
    Map<String, String> content = const <String, String>{},
    Map<String, ImageFingerprint> looks = const <String, ImageFingerprint>{},
    Set<String> cameraPhotoIds = const <String>{},
    List<String>? contentAsked,
    List<String>? looksAsked,
  }) => findRepeats(
    items,
    contentKey: (i) async {
      contentAsked?.add(i.id);
      return content[i.id];
    },
    fingerprint: (i) async {
      looksAsked?.add(i.id);
      return looks[i.id];
    },
    cameraPhotoIds: cameraPhotoIds,
  );

  group('exact copies', () {
    test('need the same size and the same content', () async {
      final groups = await find(
        [item('a', day: 2), item('b'), item('c'), item('d', bytes: 999)],
        content: {'a': 'x', 'b': 'x', 'c': 'y', 'd': 'x'},
      );
      expect(words(groups), ['b = a ~ ']);
    });

    test('content is read only when sizes are equal', () async {
      final asked = <String>[];
      await find([
        item('a'),
        item('b'),
        item('c', bytes: 5),
      ], contentAsked: asked);
      expect(asked, ['a', 'b']);
    });

    test('files that cannot be read are never copies', () async {
      expect(await find([item('a'), item('b')]), isEmpty);
    });

    test('an unknown size is not compared', () async {
      final asked = <String>[];
      final groups = await find(
        [item('a', bytes: 0), item('b', bytes: 0)],
        content: {'a': 'x', 'b': 'x'},
        contentAsked: asked,
      );
      expect(groups, isEmpty);
      expect(asked, isEmpty);
    });
  });

  group('near-copies', () {
    test('keep the largest', () async {
      final groups = await find(
        [
          item('small', side: 500, bytes: 10),
          item('large', bytes: 20, day: 9),
          item('compressed', bytes: 15),
        ],
        looks: {'small': look(0), 'large': look(1), 'compressed': look(3)},
      );
      expect(words(groups), ['large =  ~ compressed small']);
      expect(groups.single.id, 'large');
    });

    test('keep the oldest when the size ties, in any order', () async {
      final items = [item('new', day: 3), item('old'), item('mid', day: 2)];
      final looks = {for (final i in items) i.id: look(7)};
      for (final order in [items, items.reversed.toList()]) {
        expect(words(await find(order, looks: looks)), ['old =  ~ mid new']);
      }
    });

    test('bring their own exact copies along and are read once', () async {
      final asked = <String>[];
      final groups = await find(
        [
          item('a', bytes: 20),
          item('b', bytes: 10),
          item('b2', bytes: 10, day: 2),
        ],
        content: {'b': 'x', 'b2': 'x'},
        looks: {'a': look(0), 'b': look(0)},
        looksAsked: asked,
      );
      expect(words(groups), ['a =  ~ b b2']);
      expect(asked, ['a', 'b']);
    });

    test('are allowed 7 differing bits and no more', () async {
      final items = [item('a', bytes: 2), item('b', bytes: 1)];
      expect(
        await find(items, looks: {'a': look(0), 'b': look(0x0101010101010100)}),
        hasLength(1),
      );
      expect(
        await find(items, looks: {'a': look(0), 'b': look(0x0101010101010101)}),
        isEmpty,
      );
    });

    test('need the same colours and the same shape', () async {
      final items = [item('a', bytes: 2), item('b', bytes: 1)];
      expect(
        await find(items, looks: {'a': look(0), 'b': look(0, colour: 130)}),
        isEmpty,
      );
      expect(
        await find(
          items,
          looks: {'a': look(0), 'b': look(0, aspectRatio: 1.2)},
        ),
        isEmpty,
      );
    });

    test('are compared with the kept copy, so changes cannot chain', () async {
      final groups = await find(
        [item('a', bytes: 3), item('b', bytes: 2), item('c', bytes: 1)],
        looks: {'a': look(0), 'b': look(0x3f), 'c': look(0xfff)},
      );
      expect(words(groups), ['a =  ~ b']);
    });

    test('join the closest of two kept copies', () async {
      final groups = await find(
        [item('a', bytes: 3), item('b', bytes: 2), item('c', bytes: 1)],
        looks: {'a': look(0), 'b': look(0xfff), 'c': look(0x7f)},
      );
      expect(words(groups), ['b =  ~ c']);
    });
  });

  test('photos from the camera are never grouped, not even read', () async {
    final asked = <String>[];
    final groups = await find(
      [
        item('a', source: MediaSource.camera),
        item('b', source: MediaSource.camera),
        item('c'),
        item('d'),
      ],
      content: {for (final id in 'abcd'.split('')) id: 'x'},
      looks: {for (final id in 'abcd'.split('')) id: look(0)},
      cameraPhotoIds: {'d'},
      contentAsked: asked,
      looksAsked: asked,
    );
    expect(groups, isEmpty);
    expect(asked, ['c']);
  });

  test('videos are matched by content only', () async {
    final asked = <String>[];
    final groups = await find(
      [item('a', isVideo: true), item('b', isVideo: true)],
      content: {'a': 'x', 'b': 'x'},
      looksAsked: asked,
    );
    expect(words(groups), ['a = b ~ ']);
    expect(asked, isEmpty);
  });

  test('leaving out hashes without a similar one changes no group', () {
    final random = math.Random(5);
    final looks = <String, ImageFingerprint>{};
    final hashes = <String, int>{};
    for (var i = 0; i < 3000; i++) {
      // Few different bits, so that many are close and many just too far.
      var hash = 0;
      for (var bit = 0; bit < 9; bit++) {
        hash |= 1 << random.nextInt(64);
      }
      looks['$i'] = look(hash);
      hashes['$i'] = hash;
    }
    final similar = idsWithSimilarHash(hashes);
    expect(similar.length, inExclusiveRange(100, 2900));
    final groups = <RepeatGroup>[
      for (final id in looks.keys) RepeatGroup(best: item(id)),
    ];
    expect(
      words(joinNearCopies(groups, {for (final id in similar) id: looks[id]!})),
      words(joinNearCopies(groups, looks)),
    );
    expect(idsWithSimilarHash({}), isEmpty);
  });

  test('10,000 hashes are grouped in under 2 seconds', () {
    final random = math.Random(3);
    int hash() => (random.nextInt(1 << 32) << 32) | random.nextInt(1 << 32);
    final groups = <RepeatGroup>[];
    final looks = <String, ImageFingerprint>{};
    void add(String id, int bytes, int hash) {
      groups.add(RepeatGroup(best: item(id, bytes: bytes)));
      looks[id] = look(hash);
    }

    // 8,000 images. The first 1,000 have two near-copies each, up to 6 bits
    // away.
    for (var i = 0; i < 8000; i++) {
      final original = hash();
      add('$i', 30, original);
      if (i >= 1000) continue;
      for (var copy = 1; copy <= 2; copy++) {
        var changed = original;
        for (var bit = 0; bit < 6; bit++) {
          changed ^= 1 << random.nextInt(64);
        }
        add('$i-$copy', 30 - copy, changed);
      }
    }
    expect(groups, hasLength(10000));
    groups.shuffle(random);

    final watch = Stopwatch()..start();
    final joined = joinNearCopies(groups, looks);
    watch.stop();
    printOnFailure('Took ${watch.elapsedMilliseconds} ms');

    expect(joined, hasLength(8000));
    for (final group in joined.where((g) => g.nearCopies.isNotEmpty)) {
      expect(group.nearCopies.map((i) => i.id).toSet(), {
        '${group.id}-1',
        '${group.id}-2',
      });
    }
    expect(watch.elapsedMilliseconds, lessThan(2000));
  });
}
