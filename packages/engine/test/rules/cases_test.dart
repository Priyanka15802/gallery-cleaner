import 'dart:io';

import 'package:contracts/contracts.dart';
import 'package:engine/src/guards/safety_facts.dart';
import 'package:engine/src/rules/decision_rules.dart';
import 'package:engine/src/rules/rule_book.dart';
import 'package:flutter_test/flutter_test.dart';

import 'read_rule_book.dart';

/// `cases.csv`: invented images with the answer a person would give.
///
/// `answer` is a shelf, or `none` for an image that is left alone. After a
/// colon comes the festival key or the guard. A bar separates answers that are
/// equally right. `birthdays:unticked` is a card for somebody with a name.
void main() {
  final rules = DecisionRules(readRuleBook());
  final lines = File('test/rules/cases.csv').readAsLinesSync().skip(1).toList();
  final wrong = <String>[];
  final wrongTicks = <String>[];
  var ticked = 0;

  for (final (i, line) in lines.indexed) {
    final [answer, source, date, designed, text] = splitCsvLine(line);
    final finding = rules.decide(
      ImageFacts(
        item: MediaItem(
          id: 'case-$i',
          source: MediaSource.values.byName(source),
          bytes: 100000,
          width: 1080,
          height: 1080,
          addedAt: DateTime.parse('$date 09:00'),
        ),
        text: text,
        designed: designed.isEmpty ? null : double.parse(designed),
        safety: SafetyFacts(
          hasCameraDetails: source == 'camera',
          lookedTwice: true,
        ),
      ),
    );
    final allowed = answer.split('|');
    if (!allowed.any((a) => _agrees(finding, a))) {
      wrong.add('$line\n    got ${_describe(finding)}');
    }
    if (finding != null && finding.tickedInAdvance) {
      ticked++;
      if (!allowed.any((a) => a.split(':').first == finding.shelf.name)) {
        wrongTicks.add(line);
      }
    }
  }

  test('at least 300 cases, and every answer is right', () {
    expect(lines.length, greaterThanOrEqualTo(300));
    expect(wrong, isEmpty, reason: '\n${wrong.join('\n')}');
  });

  test('ticked images are forwards', () {
    expect(ticked, greaterThan(100));
    expect(wrongTicks, isEmpty, reason: '\n${wrongTicks.join('\n')}');
  });
}

bool _agrees(Finding? finding, String answer) {
  if (finding == null) return answer == 'none';
  final [shelf, ...detail] = answer.split(':');
  if (finding.shelf.name != shelf) return false;
  if (finding.shelf == Shelf.devotional || finding.shelf == Shelf.notSure) {
    if (finding.tickedInAdvance) return false;
  }
  if (detail.isEmpty) return true;
  if (detail.single == 'unticked') return !finding.tickedInAdvance;
  return finding.festivalKey == detail.single ||
      finding.guards.any((g) => g.name == detail.single);
}

String _describe(Finding? f) => f == null
    ? 'none'
    : '${f.shelf.name} ${f.confidence} ${f.festivalKey ?? ''} '
          '${f.guards.map((g) => g.name).join(' ')}';
