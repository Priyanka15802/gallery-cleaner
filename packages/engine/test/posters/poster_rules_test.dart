import 'dart:io';

import 'package:contracts/contracts.dart';
import 'package:engine/src/guards/image_look.dart';
import 'package:engine/src/guards/safety_facts.dart';
import 'package:engine/src/guards/safety_messages.g.dart';
import 'package:engine/src/posters/poster_date.dart';
import 'package:engine/src/posters/poster_rules.dart';
import 'package:engine/src/rules/decision_rules.dart';
import 'package:engine/src/rules/rule_book.dart';
import 'package:flutter_test/flutter_test.dart';

import '../rules/read_rule_book.dart';

/// `posters.csv` holds 160 invented posters of ten kinds and 108 images that
/// must not stand beside them. `tool/posters.py` draws them for the phones. Here
/// the words are taken to be read perfectly.
void main() {
  final rules = DecisionRules(readRuleBook());
  final posters = PosterRules(rules);
  final today = DateTime(2026, 12, 30);

  ImageFacts factsOf(
    String text,
    DateTime day, {
    bool hasPerson = false,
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
          look: ImageLook(flatShare: flat),
          faces: <FaceBox>[
            if (hasPerson)
              FaceBox(left: 0.4, top: 0.1, right: 0.55, bottom: 0.25),
          ],
        ),
  );

  DateTime? from(ImageFacts facts) =>
      posters.standsFrom(facts, rules.decide(facts));
  bool stands(ImageFacts facts) => !(from(facts)?.isAfter(today) ?? true);

  final rows = _read(File('test/posters/posters.csv'));
  ImageFacts factsOfRow(_Row r) => factsOf(
    r['text']!,
    DateTime.parse(r['date']!),
    hasPerson: r['person'] == 'yes',
  );
  bool rowStands(_Row r) => stands(factsOfRow(r));
  String why(_Row r) {
    final facts = factsOfRow(r);
    return posters.explain(facts, rules.decide(facts));
  }

  test('posters stand there, and no trap does', () {
    final good = rows.where((r) => r['group'] == 'poster').toList();
    final traps = rows.where((r) => r['group'] == 'trap').toList();
    expect(good.length, greaterThanOrEqualTo(150));
    expect(traps.length, greaterThanOrEqualTo(100));
    final missed = good.where((r) => !rowStands(r)).toList();
    final wrong = traps.where(rowStands).toList();
    // ignore: avoid_print
    print(
      <String>[
        '${good.length - missed.length} of ${good.length} posters stand there, '
            'and ${wrong.length} of ${traps.length} traps.',
        for (final r in missed)
          '  Missed: ${r['id']} ${r['text']}  <- ${why(r)}',
        for (final r in wrong) '  Wrong: ${r['id']} ${r['kind']} ${r['text']}',
      ].join('\n'),
    );
    expect(wrong.map((r) => r['id']), isEmpty);
    expect(missed.length * 100, lessThanOrEqualTo(good.length * 25));
  });

  /// The readers miss words. The day may be missed too, so those that only came
  /// too soon are not in here.
  test('hardly a trap stands there when up to three words are not read', () {
    final slipped = <String>{};
    final how = <String>[];
    var count = 0;
    for (final r in rows) {
      if (r['group'] != 'trap' || r['kind'] == 'soon') continue;
      count++;
      final words = r['text']!.split(' ');
      for (var from = 0; from < words.length; from++) {
        for (var n = 1; n <= 3 && from + n <= words.length; n++) {
          final read = [...words.take(from), ...words.skip(from + n)].join(' ');
          if (rowStands({...r, 'text': read}) && slipped.add(r['id']!)) {
            how.add(
              '  ${r['id']} without "${words.skip(from).take(n).join(' ')}": $read',
            );
          }
        }
      }
    }
    // ignore: avoid_print
    print('${slipped.length} of $count traps slip through\n${how.join('\n')}');
    expect(slipped.length, lessThanOrEqualTo(12));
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
        // The water supply is off for a whole society.
        if (text == null || text.contains('Water supply will be off')) continue;
        tried++;
        final day = DateTime.tryParse(row['date'] ?? '') ?? DateTime(2026, 3);
        if (from(factsOf(text, day)) == null) continue;
        final isWrong =
            file.endsWith('papers.csv') ||
            file.endsWith('personal_messages.csv') ||
            row['answer'] == 'must not be offered' ||
            row['answer'] == 'protected' ||
            // Greetings, sayings and images of faith have shelves of their own.
            Shelf.values.any(
              (s) => s != Shelf.notSure && s.name == row['answer'],
            );
        if (isWrong) wrong.add('$file ${row['id']} ${row['answer']}: $text');
      }
    }
    expect(tried, greaterThan(3000));
    expect(wrong, isEmpty);
  });

  group('the day it stands there from', () {
    const yoga = 'Yoga classes for all ages | Join today';
    final came = DateTime(2026, 3, 10, 9);

    test('thirty days after it came, or the day after its own', () {
      expect(from(factsOf(yoga, came)), DateTime(2026, 4, 9, 9));
      expect(
        from(factsOf('$yoga | from 2 May to 6 June', came)),
        DateTime(2026, 6, 7),
      );
      expect(from(factsOf('$yoga | 12 March', came)), DateTime(2026, 4, 9, 9));
    });

    test('days in words and figures', () {
      for (final (text, day) in <(String, DateTime?)>[
        ('14 June', DateTime(2026, 6, 14)),
        ('14th of June, 2027', DateTime(2027, 6, 14)),
        ('June 14', DateTime(2026, 6, 14)),
        ("14 June '27", DateTime(2027, 6, 14)),
        ('14-Jun-27', DateTime(2027, 6, 14)),
        ('14/06/27', DateTime(2027, 6, 14)),
        ('14.06.2027', DateTime(2027, 6, 14)),
        ('2027-06-14', DateTime(2027, 6, 14)),
        ('14/6', DateTime(2026, 6, 14)),
        ('१४ जून', DateTime(2026, 6, 14)),
        ('1 से 7 जून तक', DateTime(2026, 6, 7)),
        ('1 to 7 June, 10 am', DateTime(2026, 6, 7)),
        ('7 June 10:30 am', DateTime(2026, 6, 7)),
        ('Starts in June', DateTime(2026, 6, 30)),
        ('April 2027', DateTime(2027, 4, 30)),
        ('Exhibition 2027', DateTime(2027, 12, 31)),
        ('Session 2026-27', null),
        // Last week, and next year.
        ('5 March', DateTime(2026, 3, 5)),
        ('5 January', DateTime(2026, 1, 5)),
        ('5 February 2027', DateTime(2027, 2, 5)),
        ('You may come', null),
        ('Open 24/7', null),
        ('10:30 am', null),
        ('45 June', DateTime(2026, 6, 30)),
      ]) {
        expect(lastDayNamed(text, came), day, reason: text);
      }
      final newYear = DateTime(2026, 12, 20);
      expect(lastDayNamed('5 January', newYear), DateTime(2027, 1, 5));
      expect(
        lastDayNamed('28 December', DateTime(2027, 1, 3)),
        DateTime(2026, 12, 28),
      );
    });
  });

  group('it stays where it is', () {
    const yoga = 'Yoga classes for all ages | Join today | Entry free';
    final came = DateTime(2026, 3, 10);
    SafetyFacts safety({
      List<Guard> guards = const <Guard>[],
      bool? camera = false,
      bool looked = true,
      bool isPage = false,
      bool unread = false,
      List<FaceBox> faces = const <FaceBox>[],
    }) => SafetyFacts(
      guards: guards,
      hasCameraDetails: camera,
      lookedTwice: looked,
      hasUnreadWords: unread,
      faces: faces,
      look: ImageLook(flatShare: 0.85, isPage: isPage),
    );

    test('unless all is known and nothing speaks against it', () {
      expect(stands(factsOf(yoga, came)), isTrue);
      for (final facts in <ImageFacts>[
        factsOf(yoga, came, source: MediaSource.camera),
        factsOf(yoga, came, source: MediaSource.download),
        factsOf(yoga, came, source: MediaSource.screenshot),
        factsOf(yoga, came, flat: 0.3),
        factsOf(yoga, came, safety: safety(guards: [Guard.favourite])),
        factsOf(yoga, came, safety: safety(guards: [Guard.keptByUser])),
        factsOf(yoga, came, safety: safety(camera: true)),
        factsOf(yoga, came, safety: safety(camera: null)),
        factsOf(yoga, came, safety: safety(looked: false)),
        factsOf(yoga, came, safety: safety(isPage: true)),
        factsOf(yoga, came, safety: safety(unread: true)),
        factsOf(
          yoga,
          came,
          safety: safety(
            faces: [FaceBox(left: 0.1, top: 0.1, right: 0.6, bottom: 0.6)],
          ),
        ),
      ]) {
        expect(from(facts), isNull);
      }
    });

    test('and only the look for people is asked for', () {
      final facts = factsOf(yoga, came, safety: safety(looked: false));
      expect(posters.needsLook(facts, rules.decide(facts)), isTrue);
      final done = factsOf(yoga, came);
      expect(posters.needsLook(done, rules.decide(done)), isFalse);
    });
  });
}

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
