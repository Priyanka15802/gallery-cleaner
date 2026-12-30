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

/// C44 and C45: drawn images (C37's cards, or C44's marks, with CARDS_CSV),
/// decided as the engine decides them on each phone, with C43's second
/// reading, from the readings of `cards_trial.yml` or `marks.yml` in READINGS
/// (`<phone>/<way>/`). Android's engine holds no tick for writing it could not
/// read in the first reading; the iPhone's does. Without readings it decides
/// nothing.
void main() {
  final env = Platform.environment;
  final rows = _rows(File(env['CARDS_CSV'] ?? '../../testdata/cards/cards.csv'));
  final book = readRuleBook();
  final rules = DecisionRules(book);
  final second = SecondReading(rules);
  final root = Directory(env['READINGS'] ?? '../../out/trial');

  test('as the engine decides', () {
    final out = <String>[];
    for (final phone in <String>['android', 'iphone']) {
      Map<String, _Read> of(String way) => phone == 'android'
          ? _android(File('${root.path}/android/$way/android.jsonl'))
          : _iphone(Directory('${root.path}/iphone/$way'), hindiOnly: way != 'as_is');
      final first = of('as_is');
      final again = <Map<String, _Read>>[of('inverted'), of('brightest')];
      for (final row in rows) {
        final id = row['id']!;
        final read = first[id];
        if (read == null) continue;
        final facts1 = _facts(row, read);
        var chosen = facts1;
        final wanted = second.isWanted(facts1);
        if (wanted) {
          final others = <ImageFacts>[
            for (final way in again)
              if (way[id] case final r?) _facts(row, r),
          ];
          chosen = second.choose(facts1, others) ?? facts1;
        }
        Map<String, Object?> say(ImageFacts f) {
          final found = rules.decide(f);
          final s = f.safety!;
          final free = ImageFacts(
            item: f.item,
            text: f.text,
            safety: SafetyFacts(
              lookedTwice: true,
              guards: s.guards,
              hasCameraDetails: false,
              look: s.look,
            ),
          );
          return <String, Object?>{
            'shelf': found?.shelf.name ?? 'none',
            'ticked': found?.tickedInAdvance ?? false,
            'reasons': [for (final r in found?.reasons ?? <Reason>[]) r.name],
            'conf': found?.confidence,
            'unread': s.seesUnreadWriting,
            'hasUnread': s.hasUnreadWords,
            'free': rules.decide(free)?.tickedInAdvance ?? false,
            'words': book.read(f.text ?? '').length,
            'text': f.text,
          };
        }

        out.add(
          jsonEncode(<String, Object?>{
            'id': id,
            'phone': phone,
            'wanted': wanted,
            'first': say(facts1),
            'final': say(chosen),
            'again': !identical(chosen, facts1),
          }),
        );
      }
    }
    File('${root.path}/engine.jsonl')
      ..createSync(recursive: true)
      ..writeAsStringSync('${out.join('\n')}\n');
    // ignore: avoid_print
    print('Decided ${out.length}.');
  });
}

typedef _Row = Map<String, String>;
typedef _Read = ({String text, bool unread, bool hasUnread});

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

/// As the engine: Android's reader says whether it saw writing it could not
/// read, and that holds no tick.
Map<String, _Read> _android(File file) {
  if (!file.existsSync()) return const <String, _Read>{};
  return <String, _Read>{
    for (final line in file.readAsLinesSync())
      if (line.trim().isNotEmpty)
        if (jsonDecode(line) case {
          'name': final String name,
          'text': final String? text,
          'unread': final bool unread,
        })
          name.split('.').first: (text: text ?? '', unread: unread, hasUnread: false),
  };
}

/// As the engine: the second reading on the iPhone is our Hindi reader alone.
Map<String, _Read> _iphone(Directory folder, {required bool hindiOnly}) {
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
    if (id == null) continue;
    final preview = (r['preview']! as List<Object?>).cast<num>();
    final words = IphoneWords.from(
      PhotoReading(
        isFavourite: false,
        faces: const <FoundBox>[],
        lines: hindiOnly ? const <ReadLine>[] : lines(r['lines']),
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
    out[id] = (text: words.text, unread: words.seesUnread, hasUnread: words.hasUnread);
  }
  return out;
}
