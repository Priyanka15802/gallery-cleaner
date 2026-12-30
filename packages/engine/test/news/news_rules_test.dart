import 'dart:io';

import 'package:contracts/contracts.dart';
import 'package:engine/src/guards/image_look.dart';
import 'package:engine/src/guards/safety_facts.dart';
import 'package:engine/src/guards/safety_messages.g.dart';
import 'package:engine/src/news/news_rules.dart';
import 'package:engine/src/posters/poster_rules.dart';
import 'package:engine/src/rules/decision_rules.dart';
import 'package:engine/src/rules/rule_book.dart';
import 'package:flutter_test/flutter_test.dart';

import '../rules/read_rule_book.dart';

/// `news.csv` holds 152 invented cuttings, tips, messages to pass on and jokes,
/// and 104 images that must not stand beside them. `tool/news.py` draws them
/// for the phones. Here the words are taken to be read perfectly. Cuttings are
/// drawn on light paper, so they are taken here to look like a page.
void main() {
  final rules = DecisionRules(readRuleBook());
  final news = NewsRules(rules);
  final posters = PosterRules(rules);
  final today = DateTime(2026, 12, 30);

  ImageFacts factsOf(
    String text,
    DateTime day, {
    bool hasPerson = false,
    bool isPage = false,
    double flat = 0.85,
    MediaSource source = MediaSource.whatsapp,
    SafetyFacts? safety,
  }) => ImageFacts(
    item: MediaItem(
      id: 'x',
      source: source,
      bytes: 100000,
      width: 1080,
      height: 1350,
      addedAt: day,
    ),
    text: text.replaceAll(' | ', '\n'),
    safety:
        safety ??
        SafetyFacts(
          hasCameraDetails: false,
          lookedTwice: true,
          look: ImageLook(
            flatShare: flat,
            isPlainAndLight: isPage,
            isPage: isPage,
          ),
          faces: <FaceBox>[
            if (hasPerson)
              FaceBox(left: 0.4, top: 0.1, right: 0.55, bottom: 0.25),
          ],
        ),
  );

  DateTime? from(ImageFacts facts) =>
      news.standsFrom(facts, rules.decide(facts));
  bool stands(ImageFacts facts) => !(from(facts)?.isAfter(today) ?? true);

  final rows = _read(File('test/news/news.csv'));
  ImageFacts factsOfRow(_Row r, {bool? isPage}) => factsOf(
    r['text']!,
    DateTime.parse(r['date']!),
    hasPerson: r['person'] == 'yes',
    isPage: isPage ?? _looksLikePage(r),
  );
  bool rowStands(_Row r, {bool? isPage}) =>
      stands(factsOfRow(r, isPage: isPage));
  String why(_Row r) {
    final facts = factsOfRow(r);
    return news.explain(facts, rules.decide(facts));
  }

  test('news, tips and messages stand there, and no trap does', () {
    final good = rows.where((r) => r['group'] == 'news').toList();
    final traps = rows.where((r) => r['group'] == 'trap').toList();
    expect(good.length, greaterThanOrEqualTo(150));
    expect(traps.length, greaterThanOrEqualTo(100));
    final missed = good.where((r) => !rowStands(r)).toList();
    final wrong = traps.where(rowStands).toList();
    final kinds = <String, List<int>>{};
    for (final r in good) {
      for (final part in [r['kind']!, r['language']!]) {
        final count = kinds.putIfAbsent(part, () => [0, 0]);
        if (rowStands(r)) count[0]++;
        count[1]++;
      }
    }
    // ignore: avoid_print
    print(
      <String>[
        '${good.length - missed.length} of ${good.length} stand there, '
            'and ${wrong.length} of ${traps.length} traps.',
        for (final MapEntry(:key, :value) in kinds.entries)
          '  $key: ${value[0]} of ${value[1]}',
        for (final r in missed)
          '  Missed: ${r['id']} ${r['kind']} ${r['text']}  <- ${why(r)}',
        for (final r in wrong) '  Wrong: ${r['id']} ${r['kind']} ${r['text']}',
      ].join('\n'),
    );
    expect(wrong.map((r) => r['id']), isEmpty);
    // The phones read less well, and need 70 of 100.
    expect(missed.length * 100, lessThanOrEqualTo(good.length * 20));
  });

  test('no trap stands there, whatever its look', () {
    for (final r in rows.where((r) => r['group'] == 'trap')) {
      for (final isPage in [false, true]) {
        expect(rowStands(r, isPage: isPage), isFalse, reason: r['id']);
      }
    }
  });

  /// The readers miss words. The day is not missed, so those that only came too
  /// soon are left out.
  test('hardly a trap stands there when up to three words are not read', () {
    final slipped = <String>{};
    final how = <String>[];
    var count = 0;
    for (final r in rows) {
      if (r['group'] != 'trap' || r['kind'] == 'recent') continue;
      count++;
      final words = r['text']!.split(' ');
      for (var from = 0; from < words.length; from++) {
        for (var n = 1; n <= 3 && from + n <= words.length; n++) {
          final read = [...words.take(from), ...words.skip(from + n)].join(' ');
          if (rowStands({...r, 'text': read}) && slipped.add(r['id']!)) {
            how.add(
              '  ${r['id']} without "${words.skip(from).take(n).join(' ')}": '
              '$read',
            );
          }
        }
      }
    }
    // ignore: avoid_print
    print('${slipped.length} of $count traps slip through\n${how.join('\n')}');
    expect(slipped.length, lessThanOrEqualTo(10));
  });

  test('an image stands in one place only', () {
    for (final r in rows) {
      final facts = factsOfRow(r);
      final finding = rules.decide(facts);
      if (news.standsFrom(facts, finding) == null) continue;
      expect(posters.standsFrom(facts, finding), isNull, reason: r['id']);
      expect(finding?.shelf, anyOf(isNull, Shelf.notSure, Shelf.protected));
      expect(finding?.tickedInAdvance ?? false, isFalse, reason: r['id']);
    }
    // The drawn posters of B73 stand among the posters, not here.
    for (final r in _read(File('test/posters/posters.csv'))) {
      final facts = factsOf(r['text']!, DateTime.parse(r['date']!));
      expect(
        news.standsFrom(facts, rules.decide(facts)),
        isNull,
        reason: '${r['id']} ${r['text']}',
      );
    }
  });

  /// Everything that was invented for the other rules, as if it had come through
  /// a chat, long ago and as a drawn card.
  test('no paper and no message from the other exams', () {
    final wrong = <String>[];
    var tried = 0;
    for (final (file, column) in <(String, String)>[
      ('../../docs/input/exam.csv', 'text_on_image'),
      ('../../docs/input/exam2.csv', 'text_on_image'),
      ('../../docs/input/exam_long.csv', 'text_on_image'),
      ('../../docs/input/exam_screenshots.csv', 'text_on_image'),
      ('../../testdata/cards/cards.csv', 'text_on_image'),
      ('test/rules/papers.csv', 'text'),
      ('test/rules/personal_messages.csv', 'text'),
      ('test/rules/cases.csv', 'text'),
    ]) {
      if (!File(file).existsSync()) continue;
      for (final row in _read(File(file))) {
        final text = row[column];
        if (text == null) continue;
        tried++;
        final day = DateTime.tryParse(row['date'] ?? '') ?? DateTime(2026, 3);
        for (final isPage in [false, true]) {
          if (from(factsOf(text, day, isPage: isPage)) == null) continue;
          final isWrong =
              file.endsWith('papers.csv') ||
              file.endsWith('personal_messages.csv') ||
              row['answer'] == 'must not be offered' ||
              row['answer'] == 'protected' ||
              // Greetings, sayings and images of faith have shelves of their
              // own.
              Shelf.values.any(
                (s) => s != Shelf.notSure && s.name == row['answer'],
              );
          if (isWrong) {
            wrong.add('$file ${row['id']} ${row['answer']} $isPage: $text');
          }
        }
      }
    }
    expect(tried, greaterThan(3000));
    expect(wrong, isEmpty);
  });

  group('it stays where it is', () {
    const tips =
        '5 Health Tips for Winter | Drink warm water through the day | '
        'Eat seasonal fruits | Walk for 30 minutes in the morning sun | '
        'Sleep for 8 hours | Keep your feet warm';
    final came = DateTime(2026, 3, 10, 9);
    SafetyFacts safety({
      List<Guard> guards = const <Guard>[],
      bool? camera = false,
      bool looked = true,
      bool unread = false,
      bool unreadWriting = false,
      List<FaceBox> faces = const <FaceBox>[],
    }) => SafetyFacts(
      guards: guards,
      hasCameraDetails: camera,
      lookedTwice: looked,
      hasUnreadWords: unread,
      seesUnreadWriting: unreadWriting,
      faces: faces,
      look: const ImageLook(flatShare: 0.85),
    );

    test('thirty days after it came', () {
      expect(from(factsOf(tips, came)), DateTime(2026, 4, 9, 9));
      expect(stands(factsOf(tips, DateTime(2026, 12, 1))), isFalse);
      expect(stands(factsOf(tips, DateTime(2026, 11, 29))), isTrue);
    });

    test('unless all is known and nothing speaks against it', () {
      expect(stands(factsOf(tips, came)), isTrue);
      for (final facts in <ImageFacts>[
        factsOf(tips, came, source: MediaSource.camera),
        factsOf(tips, came, source: MediaSource.download),
        factsOf(tips, came, source: MediaSource.screenshot),
        factsOf(tips, came, flat: 0.3),
        factsOf(tips, came, safety: safety(guards: [Guard.favourite])),
        factsOf(tips, came, safety: safety(guards: [Guard.keptByUser])),
        factsOf(tips, came, safety: safety(camera: true)),
        factsOf(tips, came, safety: safety(camera: null)),
        factsOf(tips, came, safety: safety(looked: false)),
        factsOf(tips, came, safety: safety(unread: true)),
        factsOf(tips, came, safety: safety(unreadWriting: true)),
        factsOf(
          tips,
          came,
          safety: safety(
            faces: [FaceBox(left: 0.1, top: 0.1, right: 0.6, bottom: 0.6)],
          ),
        ),
        factsOf('Health tips | Drink water', came),
        factsOf('$tips | Dear Mr. Verma', came),
        factsOf('$tips | Account no 0012 3456 7890', came),
        factsOf('$tips | Om Namah Shivaya', came),
      ]) {
        expect(from(facts), isNull, reason: facts.text);
      }
    });

    test('and only the look for people is asked for', () {
      final facts = factsOf(tips, came, safety: safety(looked: false));
      expect(news.needsLook(facts, rules.decide(facts)), isTrue);
      final done = factsOf(tips, came);
      expect(news.needsLook(done, rules.decide(done)), isFalse);
    });
  });
}

/// How `tool/news.py` draws them: cuttings and long jokes on light paper.
bool _looksLikePage(Map<String, String> r) => r['kind'] == 'cutting';

typedef _Row = Map<String, String>;

List<_Row> _read(File file) {
  final [titles, ...lines] = <List<String>>[
    for (final line in file.readAsLinesSync())
      if (line.isNotEmpty) splitCsvLine(line),
  ];
  return <_Row>[
    for (final line in lines)
      <String, String>{
        for (final (i, title) in titles.indexed)
          if (i < line.length) title: line[i],
      },
  ];
}
