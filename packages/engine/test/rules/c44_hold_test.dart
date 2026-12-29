import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'read_rule_book.dart';

/// C44, a count only: how many ticked cards carry a line of their own that
/// the rule book does not know (a name, a place) or that holds figures.
void main() {
  final book = readRuleBook();
  final letters = RegExp(r'\p{L}{3,}', unicode: true);
  final digits = RegExp('[0-9०-९]');
  final year = RegExp(r'^20[0-9]{2}$');

  bool knownIn(List<String> words) {
    final known = List<bool>.filled(words.length, false);
    for (final m in book.find(words)) {
      known.fillRange(m.start, m.end, true);
    }
    for (final m in book.findNoNames(words)) {
      known.fillRange(m.start, m.end, true);
    }
    return known.any((k) => k);
  }

  String? strange(String text) {
    final lines = text.split('\n').where((l) => l.trim().isNotEmpty).toList();
    if (lines.length < 2) return null;
    String? found;
    for (final line in lines) {
      final words = book.read(line);
      final anyKnown = knownIn(words);
      final figures = words
          .where((w) => digits.hasMatch(w) && !year.hasMatch(w))
          .join()
          .replaceAll(RegExp(r'[^0-9०-९]'), '')
          .length;
      if (!anyKnown && letters.hasMatch(line)) found ??= 'A: $line';
      if (figures >= 2) found ??= 'B: $line';
    }
    return found;
  }

  test('count', () {
    final counts = <String, int>{};
    for (final l in File('../../testdata/c44/texts.jsonl').readAsLinesSync()) {
      final d = jsonDecode(l) as Map<String, Object?>;
      final s = strange(d['text']! as String);
      final key = '${d['set']} ${d['phone']} ticked=${d['ticked']} '
          '${s == null ? '-' : s.substring(0, 1)}';
      counts[key] = (counts[key] ?? 0) + 1;
      if (s != null && d['ticked'] == true) {
        print('C44HOLD-EX ${d['set']} ${d['phone']} ${d['id']} $s');
      }
    }
    for (final e in (counts.entries.toList()..sort((a, b) => a.key.compareTo(b.key)))) {
      print('C44HOLD ${e.key}: ${e.value}');
    }
  });
}
