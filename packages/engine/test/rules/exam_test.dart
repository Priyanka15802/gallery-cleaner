import 'dart:io';

import 'package:contracts/contracts.dart';
import 'package:engine/src/gallery/media_source.dart';
import 'package:engine/src/guards/image_look.dart';
import 'package:engine/src/guards/safety_facts.dart';
import 'package:engine/src/guards/safety_messages.g.dart';
import 'package:engine/src/rules/decision_rules.dart';
import 'package:engine/src/rules/rule_book.dart';
import 'package:engine/src/rules/why_not.dart';
import 'package:flutter_test/flutter_test.dart';

import 'read_rule_book.dart';

/// Track C's three exams: 400 invented images from a whole year, 300 from
/// January and 240 with a whole wish or message after the greeting. They are
/// described in words, with the answer a careful person would give.
/// `docs/input/exam_README.md` explains them.
///
/// They show what the rules miss. Never write a rule or a word from their rows.
/// Text recognition is taken to be perfect, and the picture itself is known
/// only from the column `other_clues`, so this measures the rules and not the
/// whole engine. A phone does not read Tamil or Bengali, for example.
void main() {
  final rules = DecisionRules(readRuleBook());
  _exam(
    rules,
    'exam.csv',
    atLeast: 120,
    outOfReach: const <String>{
      'E347', // kept in a gallery app's own album, which Android does not show us
      'E348', // the sign of faith is in the picture, not in the words
    },
  );
  _exam(rules, 'exam2.csv', atLeast: 110);
  _exam(rules, 'exam_long.csv', atLeast: 65);
}

void _exam(
  DecisionRules rules,
  String name, {
  required int atLeast,
  Set<String> outOfReach = const <String>{},
}) {
  final file = File('../../docs/input/$name');
  if (!file.existsSync()) {
    test(name, () {}, skip: 'docs/input/$name is not here');
    return;
  }
  final exam = _Exam(rules, file);

  // ignore: avoid_print
  test('$name: the score', () => print('$name: ${exam.score}'));

  test('$name: whatever has such words is ticked or has a reason', () {
    for (final row in exam.rows) {
      final seen = rules.explain(exam.factsOf(row));
      expect(seen.isTicked, exam.ticks(row), reason: row['id']);
      if (seen.isTicked || seen.kinds.isEmpty) continue;
      expect(seen.reasons, isNotEmpty, reason: row['id']);
      expect(seen.reasons, isNot(contains(WhyNot.secondLook)));
    }
  });

  test('$name: ticked images are forwards', () {
    expect(exam.may.where(exam.ticks).length, greaterThanOrEqualTo(atLeast));
    expect(exam.wrong.length / exam.ticked.length, lessThan(0.05));
  });

  test('$name: nothing is ticked that must not be', () {
    final others = exam.wrong.where((r) => !outOfReach.contains(r['id']));
    expect(others.map(exam.describe), isEmpty);
  });

  if (!outOfReach.contains('E347')) return;
  test('an album that only a gallery app knows is still out of reach', () {
    // Android names the WhatsApp folder and nothing else for E347. If this
    // fails, the gap is closed: take E347 out of the list above.
    final kept = exam.rows.singleWhere((r) => r['id'] == 'E347');
    expect(_isInOwnAlbum(kept), isFalse);
    expect(exam.ticks(kept), isTrue);
  });
}

/// One exam and what the rules answered.
final class _Exam {
  _Exam(DecisionRules rules, File file) : rows = _read(file) {
    for (final row in rows) {
      _found[row] = rules.decide(factsOf(row));
    }
  }

  late final Set<String> _copied = <String>{
    for (final row in rows) row['copy_of']!,
  }..remove('');

  ImageFacts factsOf(_Row row) => _facts(row, _copied);

  static const Set<String> _forwards = <String>{
    'goodMorning',
    'festivals',
    'birthdays',
    'quotes',
    'copies',
  };

  final List<_Row> rows;
  final Map<_Row, Finding?> _found = <_Row, Finding?>{};

  bool ticks(_Row row) => _found[row]?.tickedInAdvance ?? false;

  late final List<_Row> ticked = rows.where(ticks).toList();
  late final List<_Row> may = rows
      .where((r) => _forwards.contains(r['answer']))
      .toList();
  late final List<_Row> wrong = ticked
      .where((r) => !_forwards.contains(r['answer']))
      .toList();

  bool _isOnItsShelf(_Row row) {
    final finding = _found[row];
    if (finding == null) return row['answer'] == 'none';
    return finding.shelf.name == row['answer'] ||
        (finding.isBestCopy && finding.shelf == Shelf.copies);
  }

  String _got(_Row row) => _found[row]?.shelf.name ?? 'none';

  String describe(_Row row) =>
      '${row['id']} ${row['answer']} got ${_got(row)} '
      '${_found[row]?.festivalKey ?? ''} (${row['other_clues']})';

  String get score {
    final cards = rows.where((r) => r['answer'] == 'festivals').toList();
    final otherKey = cards
        .where((r) => _found[r]?.festivalKey != r['festival_key'])
        .toList();
    final guarded = rows.where((r) => r['answer'] == 'protected').toList();
    final unsafe = guarded.where((r) => _found[r]?.shelf != Shelf.protected);
    final elsewhere = rows.where((r) => !_isOnItsShelf(r)).toList();
    return <String>[
      '${ticked.length} ticked, ${wrong.length} of them wrongly. '
          '${may.where(ticks).length} of ${may.length} forwards ticked. '
          '${rows.length - elsewhere.length} of ${rows.length} on their shelf. '
          '${cards.length - otherKey.length} of ${cards.length} festival keys. '
          '${guarded.length - unsafe.length} of ${guarded.length} protected.',
      ...wrong.map((r) => '  Wrong tick: ${describe(r)}'),
      ..._byKind('Forwards not ticked', may.where((r) => !ticks(r)), _whyNot),
      ..._byKind(
        'On another shelf',
        elsewhere,
        (r) => '${r['answer']}, got ${_got(r)}',
      ),
      ..._byKind(
        'Another festival key',
        otherKey,
        (r) => '${r['festival_key']}, got ${_found[r]?.festivalKey ?? _got(r)}',
      ),
      ..._byKind('Guarded, but not on Kept safe', unsafe, _got),
    ].join('\n');
  }

  String _whyNot(_Row row) {
    final finding = _found[row];
    if (finding == null) return 'nothing recognised';
    if (finding.isBestCopy) return 'the copy that stays';
    if (finding.guards.isNotEmpty) return 'guard ${finding.guards.first.name}';
    if (finding.shelf == Shelf.devotional) return 'words of faith';
    return finding.confidence > 40 ? 'too little certainty' : 'unclear words';
  }

  /// The row numbers of each kind of miss, the largest kind first.
  static List<String> _byKind(
    String title,
    Iterable<_Row> rows,
    String Function(_Row) kindOf,
  ) {
    final kinds = <String, List<String>>{};
    for (final row in rows) {
      kinds.putIfAbsent(kindOf(row), () => <String>[]).add(row['id']!);
    }
    final sorted = kinds.entries.toList()
      ..sort((a, b) => b.value.length.compareTo(a.value.length));
    return <String>[
      '  $title: ${rows.length}',
      for (final MapEntry(:key, :value) in sorted)
        '    ${value.length} $key: ${value.join(' ')}',
    ];
  }

  static List<_Row> _read(File file) {
    final [titles, ...lines] = <List<String>>[
      for (final line in file.readAsLinesSync())
        if (line.isNotEmpty) splitCsvLine(line),
    ];
    return <_Row>[
      for (final line in lines)
        <String, String>{
          for (final (i, title) in titles.indexed) title: line[i],
        },
    ];
  }
}

typedef _Row = Map<String, String>;

ImageFacts _facts(_Row row, Set<String> copied) {
  final clues = row['other_clues']!;
  final copyOf = row['copy_of']!;
  final isBest = copied.contains(row['id']);
  final shown = clues.replaceAll(_notShown, '');
  final hasFace = _face.hasMatch(shown);
  return ImageFacts(
    item: MediaItem(
      id: row['id']!,
      source: _source(row),
      bytes: 100000,
      width: 1080,
      height: 1080,
      addedAt: DateTime.parse('${row['date']} 09:00'),
    ),
    text: row['text_on_image'],
    repeat: copyOf.isEmpty && !isBest
        ? null
        : RepeatFacts(
            group: isBest ? row['id']! : copyOf,
            isBest: isBest,
            sameBytes: true,
          ),
    safety: SafetyFacts(
      lookedTwice: true,
      guards: <Guard>[
        if (clues.contains('marked as favourite')) Guard.favourite,
        if (clues.contains('tapped Keep in this app') || _isInOwnAlbum(row))
          Guard.keptByUser,
      ],
      hasCameraDetails: RegExp('(?<!no )camera details from').hasMatch(clues),
      faces: <FaceBox>[
        if (hasFace) FaceBox(left: 0.3, top: 0.2, right: 0.7, bottom: 0.6),
      ],
      // A real photo has grain, a card is smooth.
      look: _photo.hasMatch(shown)
          ? ImageLook.unknown
          : const ImageLook(flatShare: 0.8),
    ),
  );
}

/// Albums on an iPhone have names. Folders on Android are the real ones.
MediaSource _source(_Row row) {
  final folder = row['folder']!;
  if (folder.startsWith('iPhone Photos')) {
    if (folder.contains('WhatsApp')) return MediaSource.whatsapp;
    return row['other_clues']!.contains('camera details from this iPhone')
        ? MediaSource.camera
        : MediaSource.other;
  }
  return mediaSourceOf(folder: '$folder/', name: row['file_name']!);
}

/// As the galleries say it. "Recents" is not an album.
bool _isInOwnAlbum(_Row row) {
  final folder = row['folder']!;
  final album = RegExp(r'^iPhone Photos, (.+) album$').firstMatch(folder);
  return album == null
      ? isInOwnFolder(folder: '$folder/', name: row['file_name']!)
      : isOwnAlbum(album[1]!);
}

/// "Cartoon friends, no real photos" is a drawing.
final RegExp _notShown = RegExp(r'no (?:faces|real (?:photos?|people|faces))');

/// Clues about a picture in which the phone would find a large face.
final RegExp _face = RegExp(
  r'\bfaces?\b|selfie|portrait|real (\w+ )?photo|stock photo of a|'
  r'(family|wedding stage|baby|reunion|group) photo|photo of (soldiers|grandparents)|'
  "printed photo|real photo of|child's photo",
);

final RegExp _photo = RegExp(
  r'\bfaces\b|selfie|real (\w+ )?photo|camera (photo|details from)|'
  r'(family|wedding stage|baby|reunion|group|document|card|bill|receipt) photo',
);
