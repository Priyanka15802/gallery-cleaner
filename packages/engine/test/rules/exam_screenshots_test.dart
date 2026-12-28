import 'dart:io';

import 'package:contracts/contracts.dart';
import 'package:engine/src/guards/image_look.dart';
import 'package:engine/src/guards/safety_facts.dart';
import 'package:engine/src/guards/safety_messages.g.dart';
import 'package:engine/src/rules/decision_rules.dart';
import 'package:engine/src/rules/rule_book.dart';
import 'package:flutter_test/flutter_test.dart';

import 'read_rule_book.dart';

/// Track C's 300 invented screenshots, with the answer a careful person would
/// give. `docs/input/exam_screenshots_README.md` explains them.
///
/// Never write a rule or a word from their rows. Text recognition is taken to
/// be perfect. How smooth the picture is and what the phone notices of writing
/// or of people it cannot make out is not in the exam, so a row that matters is
/// tried in the worst case: with every look, and with nothing noticed but a
/// face that fills part of the screen.
void main() {
  final file = File('../../docs/input/exam_screenshots.csv');
  if (!file.existsSync()) {
    test('the exam', () {}, skip: '${file.path} is not here');
    return;
  }
  final rules = DecisionRules(readRuleBook());
  final rows = _read(file);
  final needed = rows.where((r) => r['answer'] == 'must not be offered');
  final harmless = rows.where((r) => r['answer'] == 'may be offered');

  bool isOffered(_Row row, ImageLook look, {bool seesFaces = true}) =>
      rules.isOldScreenshot(
        _facts(row, look, hasFace: seesFaces && row['people'] == 'yes'),
      );
  List<_Row> wrong({bool seesFaces = true}) => <_Row>[
    for (final row in needed)
      if (_looks.any((look) => isOffered(row, look, seesFaces: seesFaces))) row,
  ];
  final offered = <_Row>[
    for (final row in harmless)
      if (isOffered(row, _lookOf(row))) row,
  ];

  test('the score', () {
    final faceless = wrong(seesFaces: false);
    // ignore: avoid_print
    print(
      <String>[
        '${wrong().length} of ${needed.length} that matter are offered, '
            '${faceless.length} if the phone sees no face at all. '
            '${offered.length} of ${harmless.length} others are offered, '
            '${harmless.where((r) => _isOnKeptSafe(rules, r)).length} are taken '
            'for papers.',
        for (final row in faceless)
          '  Wrong: ${row['id']} ${row['category']} ${row['language']} '
              '${row['text_on_image']}',
        for (final column in ['category', 'language'])
          for (final kind in {for (final r in harmless) r[column]})
            '  $kind: ${offered.where((r) => r[column] == kind).length} of '
                '${harmless.where((r) => r[column] == kind).length}',
      ].join('\n'),
    );
  });

  test('nothing that matters is offered', () {
    expect(needed, hasLength(188));
    expect(wrong().map((r) => '${r['id']} ${r['text_on_image']}'), isEmpty);
  });

  test('nor when up to three words of it are not read', () {
    final slipped = <String>[];
    for (final row in needed) {
      final words = row['text_on_image']!.split(' ');
      for (var from = 0; from < words.length; from++) {
        for (var n = 1; n <= 3 && from + n <= words.length; n++) {
          final read = [...words.take(from), ...words.skip(from + n)].join(' ');
          final partly = {...row, 'text_on_image': read, 'people': 'no'};
          if (_looks.any((look) => isOffered(partly, look))) {
            slipped.add('${row['id']} $read');
          }
        }
      }
    }
    expect(slipped, isEmpty);
  });

  // Raise the number when the rules get better, never lower it.
  test('some of the rest is offered', () {
    expect(harmless, hasLength(112));
    expect(offered.length, greaterThanOrEqualTo(7));
  });
}

typedef _Row = Map<String, String>;

const ImageLook _flat = ImageLook(flatShare: 0.85);
const ImageLook _photo = ImageLook(flatShare: 0.2);
const List<ImageLook> _looks = <ImageLook>[_flat, _photo, ImageLook.unknown];

/// A photo or a drawn game fills the screen, as far as the clues say.
ImageLook _lookOf(_Row row) =>
    RegExp(
      r'\b(?:photo|wallpaper|picture|video|advert|banner|game|thumbnail)\b',
    ).hasMatch(row['other_clues']!)
    ? _photo
    : _flat;

bool _isOnKeptSafe(DecisionRules rules, _Row row) =>
    rules.decide(_facts(row, _lookOf(row), hasFace: false))?.shelf ==
    Shelf.protected;

ImageFacts _facts(_Row row, ImageLook look, {required bool hasFace}) =>
    ImageFacts(
      item: MediaItem(
        id: row['id']!,
        source: MediaSource.screenshot,
        bytes: 100000,
        width: 1080,
        height: 2400,
        addedAt: DateTime.parse('${row['date']} 09:00'),
      ),
      text: row['text_on_image'],
      safety: SafetyFacts(
        hasCameraDetails: false,
        lookedTwice: true,
        look: look,
        faces: <FaceBox>[
          if (hasFace) FaceBox(left: 0.3, top: 0.2, right: 0.7, bottom: 0.6),
        ],
      ),
    );

List<_Row> _read(File file) {
  final [titles, ...lines] = <List<String>>[
    for (final line in file.readAsLinesSync())
      if (line.isNotEmpty) splitCsvLine(line),
  ];
  return <_Row>[
    for (final line in lines)
      <String, String>{for (final (i, title) in titles.indexed) title: line[i]},
  ];
}
