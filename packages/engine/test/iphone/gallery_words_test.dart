import 'dart:convert';
import 'dart:io';

import 'package:contracts/contracts.dart';
import 'package:engine/src/guards/safety_facts.dart';
import 'package:engine/src/iphone/iphone_messages.g.dart';
import 'package:engine/src/iphone/iphone_words.dart';
import 'package:engine/src/rules/decision_rules.dart';
import 'package:flutter_test/flutter_test.dart';

import '../gallery.dart';
import '../rules/read_rule_book.dart';
import 'fake_iphone.dart';

/// What Apple's Vision and our Hindi reader really answered for the test
/// gallery, on a Mac with an Apple processor on 25 December 2026. All Hindi
/// images are in it and a third of the others. `tool/hindi_on_mac.sh` makes it.
void main() {
  final gallery = TestGallery();
  final labels = <String, GalleryImage>{
    for (final image in gallery.images) image['path']!: image,
  };
  final rules = DecisionRules(readRuleBook());
  final read = <GalleryImage, IphoneWords>{
    for (final row
        in utf8
            .decode(
              gzip.decode(
                File('test/iphone/gallery_readings.jsonl.gz').readAsBytesSync(),
              ),
            )
            .split('\n')
            .map((line) => jsonDecode(line) as Map<String, Object?>))
      labels[row['path']]!: IphoneWords.from(_reading(row)),
  };
  final found = <GalleryImage, Finding?>{
    for (final MapEntry(key: image, value: words) in read.entries)
      image: rules.decide(
        gallery.facts(
          image,
          SafetyFacts(hasUnreadWords: words.hasUnread, lookedTwice: true),
          text: words.text,
        ),
      ),
  };
  final ticked = <GalleryImage>[
    for (final MapEntry(key: image, value: finding) in found.entries)
      if (finding?.tickedInAdvance ?? false) image,
  ];
  String describe(GalleryImage image) =>
      '${image['kind']} "${image['text']}" read as "${read[image]!.text}" '
      'got ${found[image]?.shelf.name}';

  test('nothing is ticked that must not be', () {
    final wrong = ticked.where((image) => image['may_tick'] != 'yes');
    expect(wrong.map(describe), isEmpty);
  });

  // The iPhone once ticked a copy of a Hindi prayer that nobody had read.
  test('an equal copy is ticked only if its true words allow it', () {
    bool isTicked(GalleryImage image, String text, {bool unread = false}) =>
        rules
            .decide(
              ImageFacts(
                item: gallery.facts(image, const SafetyFacts()).item,
                text: text,
                safety: SafetyFacts(hasUnreadWords: unread, lookedTwice: true),
                repeat: RepeatFacts(
                  group: 'a',
                  sameBytes: true,
                  bestText: text,
                ),
              ),
            )
            ?.tickedInAdvance ??
        false;

    final wrong = <GalleryImage>[
      for (final MapEntry(key: image, value: words) in read.entries)
        if (isTicked(image, words.text, unread: words.hasUnread) &&
            !isTicked(image, image['text']!))
          image,
    ];
    expect(wrong.map(describe), isEmpty);
  });

  test('most Hindi forwards are ticked', () {
    final may = read.keys.where(
      (image) => image['may_tick'] == 'yes' && image['language'] == 'hi',
    );
    final share = may.where(ticked.contains).length / may.length;
    // ignore: avoid_print
    print('${(share * 100).round()} of 100 Hindi forwards are ticked');
    expect(share, greaterThan(0.6));
  });

  test('every Hindi paper is protected by its words alone', () {
    final papers = read.keys.where(
      (image) =>
          image['language'] == 'hi' &&
          image['guards']!.isNotEmpty &&
          image['guards'] != 'takenWithCamera',
    );
    expect(papers.length, greaterThan(20));
    final lost = papers.where((i) => found[i]?.shelf != Shelf.protected);
    expect(lost.map(describe), isEmpty);
  });
}

PhotoReading _reading(Map<String, Object?> row) {
  FoundBox box(List<Object?> n) {
    final [left, top, right, bottom] = <double>[
      for (final x in n.skip(n.length - 4)) (x! as num).toDouble(),
    ];
    return FoundBox(left: left, top: top, right: right, bottom: bottom);
  }

  List<List<Object?>> all(String key) => <List<Object?>>[
    for (final line in row[key]! as List<Object?>) line! as List<Object?>,
  ];
  List<ReadLine> lines(String key) => <ReadLine>[
    for (final line in all(key))
      ReadLine(
        text: line[0]! as String,
        confidence: (line[1]! as num).toDouble(),
        box: box(line),
      ),
  ];
  final [width, height] = (row['size']! as List<Object?>).cast<int>();
  return reading('', lines: lines('lines'), hindiLines: lines('hindi'))
    ..textAreas = all('areas').map(box).toList()
    ..previewWidth = width
    ..previewHeight = height;
}
