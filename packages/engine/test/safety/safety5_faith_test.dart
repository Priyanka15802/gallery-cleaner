import 'package:contracts/contracts.dart';
import 'package:engine/src/guards/image_look.dart';
import 'package:engine/src/guards/safety_facts.dart';
import 'package:engine/src/news/news_rules.dart';
import 'package:engine/src/posters/poster_rules.dart';
import 'package:engine/src/rules/decision_rules.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../rules/read_rule_book.dart';
import '../scan/fake_phone.dart';

/// B81, from findings 1 and 2 of `docs/input/safety5_track_c.md`: words of faith
/// are never ticked together with others, wherever they stand.
void main() {
  setUpAll(sqfliteFfiInit);

  final rules = DecisionRules(readRuleBook());
  final news = NewsRules(rules);
  final posters = PosterRules(rules);

  ImageFacts card(String text) => ImageFacts(
    item: MediaItem(
      id: 'x',
      source: MediaSource.whatsapp,
      bytes: 100000,
      width: 1080,
      height: 1350,
      addedAt: DateTime(2026, 6, 10),
    ),
    text: text,
    safety: const SafetyFacts(
      hasCameraDetails: false,
      lookedTwice: true,
      look: ImageLook(flatShare: 0.85, isPlainAndLight: false, isPage: false),
    ),
  );

  for (final text in <String>[
    'Suvichar: Prarthana mein bahut shakti hoti hai',
    'Quote of the day: Pray more worry less',
    'Aaj ka suvichar\nGuru ki kripa se sab kuch hota hai',
    'आज का सुविचार\nप्रार्थना में बहुत शक्ति होती है',
    'Thought of the day\nHave faith and grace will find you',
  ]) {
    test('a saying of faith says that it is one: $text', () {
      final finding = rules.decide(card(text));
      expect(finding, isNotNull);
      expect(finding!.tickedInAdvance, isFalse);
      if (finding.shelf == Shelf.notSure) {
        expect(finding.reasons, contains(Reason.devotionalText));
      }
    });
  }

  for (final text in <String>[
    'Important message\nPlease pray for everyone who is ill tonight, prayer has '
        'great power\nShare this with everyone you know and forward to all groups',
    'Zaroori sandesh\nUski kripa se sab hota hai, roz subah prarthana karo aur '
        'khush raho\nPlease share this message with everyone, forward to all groups',
    'जरूरी संदेश\nउसकी कृपा से सब होता है, रोज सुबह प्रार्थना करें और खुश रहें\n'
        'यह संदेश सभी को भेजें, सभी ग्रुप में शेयर करें',
  ]) {
    test('a chain of faith is no news and no poster: $text', () {
      final facts = card(text);
      final finding = rules.decide(facts);
      expect(news.standsFrom(facts, finding), isNull);
      expect(posters.standsFrom(facts, finding), isNull);
    });
  }

  /// The rule book takes some of these for another word that is written badly.
  test('a labelled saying with any word of faith is not ticked', () {
    final ticked = <String>[
      for (final word
          in 'praying dharma rahmat kripaa kirapa devotee devotion faithful '
                  'godly holiness sacred worshipped spiritual bless miracles '
                  'religion religious mosque mandir temple christian muslim '
                  'islam hindus sikh geeta radha sita durga saraswati sadhana '
                  'aatma swarg karma देवाची गुरबानी आत्मा स्वर्ग साधना '
                  'प्रार्थनाएं कर्म मंदिर'
              .split(' '))
        for (final saying in <String>[
          'Quote of the day: Never stop, $word and hard work make you strong',
          'Quote of the day: Praying together stays together',
        ])
          if (rules.decide(card(saying))?.tickedInAdvance ?? false) saying,
    ];
    expect(ticked, isEmpty);
    // The same without one is ticked.
    final plain = rules.decide(
      card('Quote of the day: Never stop, hard work makes you strong'),
    );
    expect(plain?.tickedInAdvance, isTrue);
  });

  test('"Tick all" takes no saying of faith, also after an update', () async {
    final arrived = DateTime.now().subtract(const Duration(days: 60));
    final phone = FakePhone(<int, FakeImage>{
      1: FakeImage(
        words: 'Suvichar: Prarthana mein bahut shakti hoti hai',
        bytes: 1,
        addedAt: arrived,
      ),
      2: FakeImage(
        words: 'Quote of the day: Pray more worry less',
        bytes: 2,
        addedAt: arrived,
      ),
      3: FakeImage(
        words: 'Good Morning\nZorblat quintexa fremwick ploverdane vermilop',
        bytes: 3,
        addedAt: arrived,
      ),
      4: FakeImage(
        words:
            'Important message\nPlease pray for everyone who is ill tonight, '
            'prayer has great power\nShare this with everyone you know',
        bytes: 4,
        addedAt: arrived,
      ),
    });
    addTearDown(phone.throwAway);
    var engine = phone.engine();
    await engine.scan().drain<void>();
    expect((await engine.lookCarefully().last).passed, <String>{'3'});
    expect((await engine.newsSummary()).count, 0);
    await engine.finishSearch();

    // As version 19 left them.
    final db = await databaseFactoryFfiNoIsolate.openDatabase(
      '${phone.folder.path}/scan.db',
    );
    await db.execute(
      "UPDATE images SET reasons = 'receivedOnChat,quoteText', confidence = 75 "
      'WHERE id IN (1, 2)',
    );
    await db.execute('UPDATE images SET news_from = arrived_at WHERE id = 4');
    await db.execute('PRAGMA user_version = 19');
    await db.close();
    phone.opened.clear();

    engine = phone.engine();
    expect((await engine.lookCarefully().last).passed, <String>{'3'});
    expect((await engine.newsSummary()).count, 0);
    final onTakeALook = <String>{
      for (final finding in await engine.findings(Shelf.notSure))
        finding.item.id,
    };
    expect(onTakeALook, containsAll(<String>['1', '2', '3']));
    expect(phone.opened, isEmpty);
  });
}
