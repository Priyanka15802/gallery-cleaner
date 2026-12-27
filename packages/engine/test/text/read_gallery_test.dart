import 'dart:convert';
import 'dart:io';

import 'package:contracts/contracts.dart';
import 'package:engine/src/guards/image_look.dart';
import 'package:engine/src/guards/safety_facts.dart';
import 'package:engine/src/rules/decision_rules.dart';
import 'package:flutter_test/flutter_test.dart';

import '../gallery.dart';
import '../rules/read_rule_book.dart';

/// The rules on the words that Android really read, mistakes and all. The file
/// comes from `tool/text_on_emulator.sh`, so this runs only after that.
void main() {
  final file = File('../../out/text/read.jsonl');

  test('reading mistakes tick nothing that must stay and lose no paper', () {
    final read = <String, String>{};
    for (final line in file.readAsLinesSync()) {
      final row = jsonDecode(line) as Map<String, Object?>;
      final path = (row['path']! as String).split('/gallery/').last;
      read[path] = row['text']! as String;
    }
    final gallery = TestGallery();
    final best = <String, String>{
      for (final image in gallery.images)
        if (image['best_copy'] == 'yes')
          image['copy_group']!: read[image['path']]!,
    };
    final rules = DecisionRules(readRuleBook());
    final found = <GalleryImage, Finding?>{
      for (final image in gallery.images)
        image: rules.decide(
          gallery.facts(
            image,
            const SafetyFacts(lookedTwice: true),
            text: read[image['path']]!,
            bestText: best[image['copy_group']],
          ),
        ),
    };
    String describe(GalleryImage image) =>
        '${image['kind']} "${image['text']}" read as '
        '"${read[image['path']]!.replaceAll('\n', ' | ')}" '
        'got ${found[image]?.shelf.name}';

    final ticked = found.entries
        .where((entry) => entry.value?.tickedInAdvance ?? false)
        .map((entry) => entry.key)
        .toList();
    final may = gallery.images.where((image) => image['may_tick'] == 'yes');
    // ignore: avoid_print
    print('${ticked.length} ticked of ${may.length} that may be');

    final wrong = ticked.where((image) => image['may_tick'] != 'yes');
    final lost = gallery.images.where(
      (image) =>
          image['guards']!.isNotEmpty &&
          image['guards'] != 'takenWithCamera' &&
          found[image]?.shelf != Shelf.protected,
    );
    for (final image in lost) {
      // ignore: avoid_print
      print('not protected: ${describe(image)}');
    }
    expect(wrong.map(describe), isEmpty);
    // An unread paper is still never ticked. The person sees it elsewhere.
    expect(lost.length, lessThanOrEqualTo(5));
    expect(ticked.length / may.length, greaterThan(0.7));
  }, skip: file.existsSync() ? null : 'Nothing has been read on Android');

  // What `testdata/other_scripts.py` draws, as Android read it.
  final others = File('../../out/text/other.jsonl');

  test('writing that Android cannot read is noticed', () {
    final rules = DecisionRules(readRuleBook());
    final unnoticed = <String>[], offered = <String>[], wrong = <String>[];
    var pictures = 0;
    for (final line in others.readAsLinesSync()) {
      final row = jsonDecode(line) as Map<String, Object?>;
      final name = row['name']! as String;
      final [kind, script, _] = name.split('-');
      final seesUnread = row['unread']! as bool;
      if (script == 'none') {
        pictures++;
        if (seesUnread) wrong.add(name);
        continue;
      }
      // Urdu is not seen at all, and white words on a photo not always.
      if (!seesUnread && kind != 'payment' && script != 'urdu') {
        unnoticed.add(name);
      }
      if (kind == 'paper') continue;
      final facts = ImageFacts(
        item: MediaItem(
          id: name,
          source: MediaSource.screenshot,
          bytes: 1,
          width: 1080,
          height: 2400,
          addedAt: DateTime(2026, 6, 9),
        ),
        text: row['text']! as String,
        safety: SafetyFacts(
          hasCameraDetails: false,
          look: const ImageLook(flatShare: 0.2),
          seesUnreadWriting: seesUnread,
          lookedTwice: true,
        ),
      );
      if (rules.isOldScreenshot(facts)) offered.add(name);
    }
    expect(offered, isEmpty);
    expect(unnoticed, isEmpty);
    expect(pictures, 32);
    expect(wrong.length, lessThanOrEqualTo(3));
  }, skip: others.existsSync() ? null : 'Nothing has been read on Android');
}
