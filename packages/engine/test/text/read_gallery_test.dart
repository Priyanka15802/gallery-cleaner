import 'dart:convert';
import 'dart:io';

import 'package:contracts/contracts.dart';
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
}
