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
import 'package:engine/src/scan/second_reading.dart';
import 'package:flutter_test/flutter_test.dart';

import 'read_rule_book.dart';

/// C43: the 1,500 drawn images of C37, read by both phones in several cheap
/// ways (`testdata/cards/prepare_ways.py`, `.github/workflows/cards_trial.yml`).
/// For each way, and for each pair of ways, the rules decide whether the image
/// would be ticked if that reading came second, after the reading of today.
///
/// A second reading may tick only by the same rules as the first, and what
/// holds a tick in any of the readings, or in all their words together, holds
/// it: a paper, a word of faith, a name, a message, a face, the person's own
/// choice. `testdata/cards/score_trial.py` counts the answers.
void main() {
  final rows = _rows(File('../../testdata/cards/cards.csv'));
  final rules = DecisionRules(readRuleBook());
  final second = SecondReading(rules);
  final folder = Directory('../../out/trial');

  test('the rules on a second reading in each way', () {
    final out = <String>[];
    for (final phone in <String>['android', 'iphone']) {
      final ways = <String, Map<String, _Read>>{};
      final root = Directory('${folder.path}/$phone');
      if (!root.existsSync()) continue;
      for (final way in root.listSync().whereType<Directory>()) {
        final name = way.uri.pathSegments.where((s) => s.isNotEmpty).last;
        final read = phone == 'android'
            ? _androidReadings(File('${way.path}/android.jsonl'))
            : _iphoneReadings(way);
        if (read.isNotEmpty) ways[name] = read;
        // Not for main: the iPhone's second reading with only one of its two
        // readers, Vision (~v) or our Hindi reader (~h).
        if (phone == 'iphone' && name != 'as_is' &&
            (name == 'brightest' || name == 'inverted')) {
          ways['$name~v'] = _iphoneReadings(way, only: 'vision');
          ways['$name~h'] = _iphoneReadings(way, only: 'hindi');
        }
      }
      final first = ways['as_is'];
      if (first == null) continue;
      final others = ways.keys.where((w) => w != 'as_is').toList()..sort();
      final sets = <List<String>>[
        for (final w in others) <String>[w],
        for (final (i, a) in others.indexed)
          for (final b in others.skip(i + 1)) <String>[a, b],
      ];
      for (final row in rows) {
        final id = row['id']!;
        final firstRead = first[id];
        if (firstRead == null) continue;
        final firstTicks = _ticks(rules, row, firstRead);
        // As the engine asks (`second_reading.dart`).
        final isEligible = second.isWanted(_facts(row, firstRead));
        final answer = <String, Object?>{
          'id': id,
          'phone': phone,
          'first': firstTicks,
          'eligible': isEligible,
          // For choosing which images to read again (not for main).
          'firstUnread': firstRead.unread,
          'firstHasUnread': firstRead.hasUnread,
          'firstWords': firstRead.text
              .split(RegExp(r'\s+'))
              .where((w) => w.isNotEmpty)
              .length,
          'firstChars': firstRead.text.trim().length,
          'ms': <String, int?>{
            for (final MapEntry(:key, :value) in ways.entries)
              key: value[id]?.ms,
          },
          'alone': <String, bool>{
            for (final w in others)
              if (ways[w]![id] case final read?) w: _ticks(rules, row, read),
          },
          'second': <String, bool>{
            for (final set in sets)
              set.join('+'): _together(rules, row, <_Read>[
                firstRead,
                for (final w in set) ?ways[w]![id],
              ]),
          },
          // Not for main: all words saved together, but with the unread flags
          // of the reading that gave the tick (C46, finding 3).
          'joined': <String, bool>{
            for (final set in sets)
              set.join('+'): _joinedOwnFlags(rules, row, <_Read>[
                firstRead,
                for (final w in set) ?ways[w]![id],
              ]),
          },
          // The same, but decided on all the words together, as they would
          // then be kept.
          'merged': <String, bool>{
            for (final set in sets)
              set.join('+'): _together(rules, row, <_Read>[
                firstRead,
                for (final w in set) ?ways[w]![id],
              ], onAllWords: true),
          },
        };
        out.add(jsonEncode(answer));
      }
    }
    File('${folder.path}/decided.jsonl')
      ..createSync(recursive: true)
      ..writeAsStringSync('${out.join('\n')}\n');
    // ignore: avoid_print
    print('Decided ${out.length} readings.');
    expect(rows, hasLength(1500));
  });
}

typedef _Row = Map<String, String>;
typedef _Read = ({String text, bool unread, bool hasUnread, int? ms});

bool _ticks(DecisionRules rules, _Row row, _Read read) =>
    rules.decide(_facts(row, read))?.tickedInAdvance ?? false;

/// Ticked when one of the readings is ticked by itself, and nothing in any of
/// them, nor in all their words together, holds the tick, as in the engine's
/// [SecondReading.choose]. With [onAllWords], all their words together must be
/// ticked instead.
bool _together(
  DecisionRules rules,
  _Row row,
  List<_Read> reads, {
  bool onAllWords = false,
}) {
  final all = (
    text: reads.map((read) => read.text).join('\n'),
    unread: reads.any((read) => read.unread),
    hasUnread: reads.any((read) => read.hasUnread),
    ms: null,
  );
  final isTicked = onAllWords
      ? _ticks(rules, row, all)
      : reads.any((read) => _ticks(rules, row, read));
  if (!isTicked) return false;
  final second = SecondReading(rules);
  return !<_Read>[
    ...reads,
    all,
  ].any((read) => second.holds(_facts(row, read)));
}

bool _joinedOwnFlags(DecisionRules rules, _Row row, List<_Read> reads) {
  if (!_together(rules, row, reads)) return false;
  final ticked = reads.skip(1).firstWhere(
    (read) => _ticks(rules, row, read),
    orElse: () => reads.first,
  );
  final kept = (
    text: <String>[ticked.text, ...reads.where((r) => r != ticked).map((r) => r.text)].join('\n'),
    unread: ticked.unread,
    hasUnread: ticked.hasUnread,
    ms: null,
  );
  return _ticks(rules, row, kept);
}

ImageFacts _facts(_Row row, _Read read) {
  final folder = row['folder']!;
  final name = row['file_name']!;
  return ImageFacts(
    item: MediaItem(
      id: row['id']!,
      source: mediaSourceOf(folder: '$folder/', name: name),
      bytes: 150000,
      width: 1080,
      height: 1080,
      addedAt: DateTime.parse('${row['date']} 09:00'),
    ),
    text: read.text,
    safety: SafetyFacts(
      lookedTwice: true,
      guards: <Guard>[
        if (isInOwnFolder(folder: '$folder/', name: name)) Guard.keptByUser,
      ],
      hasCameraDetails: false,
      // Drawn by code: smooth, and nobody on it.
      look: const ImageLook(flatShare: 0.8),
      hasUnreadWords: read.hasUnread,
      seesUnreadWriting: read.unread,
    ),
  );
}

List<_Row> _rows(File file) {
  final [titles, ...lines] = <List<String>>[
    for (final line in file.readAsLinesSync())
      if (line.isNotEmpty) splitCsvLine(line),
  ];
  return <_Row>[
    for (final line in lines)
      <String, String>{for (final (i, title) in titles.indexed) title: line[i]},
  ];
}

/// One line per image: {"name": "K0001.png", "text": ..., "unread": ...,
/// "ms": ...}, as engine_lab's trial writes it.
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
            hasUnread: unread,
            ms: (jsonDecode(line) as Map<String, Object?>)['ms'] as int?,
          ),
  };
}

/// What engine_lab's part `read` saved in the iPhone simulator, put together
/// as the engine does it.
Map<String, _Read> _iphoneReadings(Directory folder, {String? only}) {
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
        lines: only == 'hindi' ? const <ReadLine>[] : lines(r['lines']),
        textAreas: <FoundBox>[
          for (final a in (r['areas']! as List<Object?>).cast<List<Object?>>())
            box(a, 0),
        ],
        hindiLines: only == 'vision' ? const <ReadLine>[] : lines(r['hindi']),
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
      ms: null,
    );
  }
  return out;
}
