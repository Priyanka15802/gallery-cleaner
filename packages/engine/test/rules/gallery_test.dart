import 'package:contracts/contracts.dart';
import 'package:engine/src/guards/safety_facts.dart';
import 'package:engine/src/rules/decision_rules.dart';
import 'package:flutter_test/flutter_test.dart';

import '../gallery.dart';
import 'read_rule_book.dart';

/// The words and answers of the test gallery in `testdata/labels.csv`, which
/// was written without looking at these rules. Text recognition is taken to be
/// perfect here, and nobody has measured whether an image is a drawn card.
void main() {
  final rules = DecisionRules(readRuleBook());
  final gallery = TestGallery();
  final images = gallery.images;

  final found = <Map<String, String>, Finding?>{
    for (final image in images)
      image: rules.decide(
        gallery.facts(image, const SafetyFacts(lookedTwice: true)),
      ),
  };
  bool ticks(Map<String, String> image) =>
      found[image]?.tickedInAdvance ?? false;
  String describe(Map<String, String> image) =>
      '${image['kind']} "${image['text']}" '
      'got ${found[image]?.shelf.name} ${found[image]?.festivalKey ?? ''}';

  test('nothing is ticked that must not be', () {
    final wrong = images.where((i) => ticks(i) && i['may_tick'] != 'yes');
    expect(wrong.map(describe), isEmpty);
  });

  test('every ticked image is on its own shelf, or is a copy', () {
    final wrong = images.where(
      (i) =>
          ticks(i) &&
          found[i]!.shelf != Shelf.copies &&
          (found[i]!.shelf.name != i['shelf'] ||
              (found[i]!.festivalKey ?? '') != i['festival_key']),
    );
    expect(wrong.map(describe), isEmpty);
  });

  test('every paper is protected', () {
    final papers = images.where(
      (i) => i['guards']!.isNotEmpty && i['guards'] != 'takenWithCamera',
    );
    expect(papers.length, greaterThan(100));
    final lost = papers.where((i) => found[i]?.shelf != Shelf.protected);
    expect(lost.map(describe), isEmpty);
  });

  test('most of what may be ticked is ticked', () {
    final may = images.where((i) => i['may_tick'] == 'yes').toList();
    final share = may.where(ticks).length / may.length;
    // 81 in 100 on 25 December 2026. The rest is mostly quotes without a
    // heading, which are gathered or left for the person to look at.
    expect(share, greaterThan(0.78));
  });
}
