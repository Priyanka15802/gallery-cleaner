import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:contracts/contracts.dart';
import 'package:engine/src/gallery/media_source.dart';
import 'package:engine/src/guards/image_look.dart';
import 'package:engine/src/guards/safety_facts.dart';
import 'package:engine/src/iphone/iphone_messages.g.dart';
import 'package:engine/src/iphone/iphone_words.dart';
import 'package:engine/src/rules/decision_rules.dart';
import 'package:engine/src/rules/rule_book.dart';
import 'package:flutter_test/flutter_test.dart';

import 'read_rule_book.dart';

/// C37: 1,000 drawn forward cards and 500 images that must not be picked, in
/// `testdata/cards/cards.csv`. Here the rules decide on each one three times:
/// on the words that are really on it, on what Android's reader read, and on
/// what the iPhone's readers read. The last two need the files that
/// `.github/workflows/cards.yml` makes. `testdata/cards/score_cards.py` turns
/// the answers into `docs/input/cards_result.md`.
///
/// Never write a rule or a word from these rows. They measure the readers and
/// the rules; C38 works from them.
///
/// C53: with `CARDS_CSV` set, for example to `testdata/cards/new_year.csv`,
/// the same is done for another drawn set.
void main() {
  final csv = Platform.environment['CARDS_CSV'];
  final rows = _read(File('../../${csv ?? 'testdata/cards/cards.csv'}'));
  final rules = DecisionRules(readRuleBook());
  final android = _androidReadings(File('../../out/cards/android.jsonl'));
  final iphone = _iphoneReadings(Directory('../../out/cards/iphone'));

  test('the rules on the true words, and on what each phone read', () {
    final out = <String>[];
    for (final row in rows) {
      final id = row['id']!;
      final answers = <String, Object?>{
        'id': id,
        'truth': _answer(rules.decide(_facts(row, _truth(row), false, false))),
      };
      for (final (name, readings) in <(String, Map<String, _Read>)>[
        ('android', android),
        ('iphone', iphone),
      ]) {
        final read = readings[id];
        if (read == null) continue;
        bool ticks(String text, {required bool flags}) =>
            rules
                .decide(
                  _facts(
                    row,
                    text,
                    flags && read.hasUnread,
                    flags && read.unread,
                  ),
                )
                ?.tickedInAdvance ??
            false;
        answers[name] = <String, Object?>{
          ..._answer(
            rules.decide(_facts(row, read.text, read.hasUnread, read.unread)),
            read.text,
          ),
          // Why a card was lost in the reading: the phone saw writing that it
          // could not read, or it broke a line where the card does not, or
          // the words themselves came out wrong.
          'unread': read.unread || read.hasUnread,
          'withoutUnread': ticks(read.text, flags: false),
          'asOneLine': ticks(read.text.replaceAll('\n', ' '), flags: false),
        };
      }
      out.add(jsonEncode(answers));
    }
    File('../../out/cards/decided.jsonl')
      ..createSync(recursive: true)
      ..writeAsStringSync('${out.join('\n')}\n');

    final ticked = rows
        .where((row) => rules.decide(_facts(row, _truth(row), false, false))
            ?.tickedInAdvance ?? false)
        .toList();
    final may = rows.where((r) => r['may_tick'] == 'yes').length;
    final right = ticked.where((r) => r['may_tick'] == 'yes').length;
    // ignore: avoid_print
    print(
      'On the true words: $right of $may forwards ticked, '
      '${ticked.length - right} wrongly. '
      'Read on Android: ${android.length}, on the iPhone: ${iphone.length}.',
    );
    if (csv == null) expect(rows, hasLength(1500));
  });
}

typedef _Row = Map<String, String>;

String _truth(_Row row) => row['text_on_image']!.replaceAll(' | ', '\n');
typedef _Read = ({String text, bool unread, bool hasUnread});

Map<String, Object?> _answer(Finding? found, [String? read]) =>
    <String, Object?>{
      'shelf': found?.shelf.name ?? 'none',
      'ticked': found?.tickedInAdvance ?? false,
      'key': found?.festivalKey,
      'text': ?read,
    };

ImageFacts _facts(_Row row, String text, bool hasUnread, bool seesUnread) {
  final folder = row['folder']!;
  final name = row['file_name']!;
  final source = mediaSourceOf(folder: '$folder/', name: name);
  return ImageFacts(
    item: MediaItem(
      id: row['id']!,
      source: source,
      bytes: 150000,
      width: 1080,
      height: 1080,
      addedAt: DateTime.parse('${row['date']} 09:00'),
    ),
    text: text,
    safety: SafetyFacts(
      lookedTwice: true,
      guards: <Guard>[
        if (isInOwnFolder(folder: '$folder/', name: name)) Guard.keptByUser,
      ],
      // C53's traps taken with the camera have its details. No C37 row does.
      hasCameraDetails: source == MediaSource.camera,
      // Drawn by code: smooth, and nobody on it.
      look: const ImageLook(flatShare: 0.8),
      hasUnreadWords: hasUnread,
      seesUnreadWriting: seesUnread,
    ),
  );
}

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

/// One line per image: {"name": "K0001.jpg", "text": ..., "unread": ...}, as
/// engine_lab writes it for the folder `other`.
Map<String, _Read> _androidReadings(File file) {
  if (!file.existsSync()) return const <String, _Read>{};
  return <String, _Read>{
    for (final line in file.readAsLinesSync())
      if (line.trim().isNotEmpty)
        if (jsonDecode(line) case {
          'name': final String name,
          'text': final String? text,
          'unread': final bool unread,
        })
          name.split('.').first: (
            text: text ?? '',
            unread: unread,
            // As the engine: on Android it holds no tick (C44).
            hasUnread: false,
          ),
  };
}

/// What engine_lab's part `read` saved in the iPhone simulator, put together
/// as the engine does it.
Map<String, _Read> _iphoneReadings(Directory folder) {
  final readings = File('${folder.path}/readings.jsonl');
  final paths = File('${folder.path}/paths.json');
  if (!readings.existsSync() || !paths.existsSync()) {
    return const <String, _Read>{};
  }
  final idOf = (jsonDecode(paths.readAsStringSync()) as Map<String, Object?>)
      .cast<String, String>();
  FoundBox box(List<Object?> v, int at) => FoundBox(
    left: (v[at]! as num).toDouble(),
    top: (v[at + 1]! as num).toDouble(),
    right: (v[at + 2]! as num).toDouble(),
    bottom: (v[at + 3]! as num).toDouble(),
  );
  List<ReadLine> lines(Object? all) => <ReadLine>[
    for (final line in (all! as List<Object?>).cast<List<Object?>>())
      ReadLine(
        text: line[0]! as String,
        confidence: (line[1]! as num).toDouble(),
        box: box(line, 2),
      ),
  ];
  final out = <String, _Read>{};
  for (final line in readings.readAsLinesSync()) {
    if (line.trim().isEmpty) continue;
    final r = jsonDecode(line) as Map<String, Object?>;
    final id = idOf[r['id']];
    if (id == null) continue; // One of the simulator's own photos.
    final preview = (r['preview']! as List<Object?>).cast<num>();
    final words = IphoneWords.from(
      PhotoReading(
        isFavourite: false,
        faces: const <FoundBox>[],
        lines: lines(r['lines']),
        textAreas: <FoundBox>[
          for (final a in (r['areas']! as List<Object?>).cast<List<Object?>>())
            box(a, 0),
        ],
        hindiLines: lines(r['hindi']),
        labels: const <ImageLabel>[],
        previewWidth: preview[0].toInt(),
        previewHeight: preview[1].toInt(),
        previewRgba: Uint8List(0),
      ),
    );
    out[id] = (
      text: words.text,
      unread: words.seesUnread,
      hasUnread: words.hasUnread,
    );
  }
  return out;
}
