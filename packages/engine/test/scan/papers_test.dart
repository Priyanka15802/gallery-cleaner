import 'dart:convert';
import 'dart:io';

import 'package:contracts/contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../gallery.dart';
import 'fake_phone.dart';

const Set<String> _papers = {'document', 'bill', 'ticket', 'medical'};

/// The privacy page says that the words on papers are not noted down. These
/// tests read the raw bytes of everything the scan leaves on the phone.
void main() {
  setUpAll(sqfliteFfiInit);

  /// Every file of the database, also the journal, one character for a byte.
  String rawFiles(FakePhone phone) => [
    for (final file in phone.folder.listSync(recursive: true).whereType<File>())
      latin1.decode(file.readAsBytesSync()),
  ].join('\n');

  bool holds(String raw, String words) =>
      raw.contains(latin1.decode(utf8.encode(words)));

  /// Makes the database remember all words that are ever written to an image,
  /// also those that are erased a moment later in the same transaction.
  Future<void> spyOnWords(FakePhone phone) async {
    final engine = phone.engine();
    await engine.scan().drain<void>();
    final db = await databaseFactoryFfiNoIsolate.openDatabase(
      '${phone.folder.path}/scan.db',
      options: OpenDatabaseOptions(singleInstance: false),
    );
    await db.execute('CREATE TABLE spy (words TEXT)');
    for (final change in ['INSERT', 'UPDATE OF words']) {
      await db.execute('''
        CREATE TRIGGER "spy on $change" AFTER $change ON images
        WHEN NEW.words IS NOT NULL
        BEGIN INSERT INTO spy VALUES (NEW.words); END''');
    }
    await db.close();
  }

  Future<List<Object?>> notedWords(FakePhone phone) async {
    final db = await databaseFactoryFfiNoIsolate.openDatabase(
      '${phone.folder.path}/scan.db',
      options: OpenDatabaseOptions(singleInstance: false, readOnly: true),
    );
    final rows = await db.query('spy');
    await db.close();
    return [for (final row in rows) row['words']];
  }

  test('no word of the papers in the test gallery is ever written', () async {
    final papers = [
      for (final image in TestGallery().images)
        if (image['guards']!.split(' ').any(_papers.contains)) image,
    ];
    expect(papers.length, greaterThan(100));
    final phone = FakePhone({});
    addTearDown(phone.throwAway);
    await spyOnWords(phone);
    const greeting = 'Good Morning\nमुस्कुराइए';
    phone.images[1] = FakeImage(words: greeting);
    for (final (i, paper) in papers.indexed) {
      phone.images[i + 2] = FakeImage(
        words: paper['text']!.replaceAll(' | ', '\n'),
        // All from a chat, so that none is safe without being read.
        bytes: int.parse(paper['bytes']!),
        content: paper['sha256'],
        addedAt: DateTime.parse(paper['date']!.substring(0, 19)),
      );
    }

    final during = StringBuffer();
    await for (final _ in phone.engine().scan()) {
      during.writeln(rawFiles(phone));
    }
    expect(phone.read.length, greaterThan(100));
    final raw = '$during${rawFiles(phone)}';

    // A greeting is there, so this way of looking does find words.
    expect(holds(raw, 'Good Morning'), isTrue);
    expect(holds(raw, 'मुस्कुराइए'), isTrue);
    final words = <String>{
      for (final paper in papers)
        for (final line in paper['text']!.split(' | ')) ...[
          line,
          ...line.split(RegExp(r'\s+')),
        ],
    }..removeWhere((w) => w.length < 5);
    expect(words.length, greaterThan(300));
    expect(words.where((w) => holds(raw, w)), isEmpty);
  });

  test('an equal file that counts as a paper gets no words either', () async {
    // A page in a screenshot is no paper by its look, but the same bytes
    // received on WhatsApp are.
    const words = 'Zanzibar holiday plans';
    final phone = FakePhone({});
    addTearDown(phone.throwAway);
    await spyOnWords(phone);
    phone.images[1] = FakeImage(
      words: words,
      bytes: 500,
      content: 'a',
      folder: 'Pictures/Screenshots/',
      isPage: true,
    );
    final engine = phone.engine();
    await engine.scan().drain<void>();
    phone.images[2] = FakeImage(
      words: words,
      bytes: 500,
      content: 'a',
      isPage: true,
    );
    await engine.scan().drain<void>();
    expect(phone.read, [1], reason: 'the second takes over from the first');
    final safe = await engine.findings(Shelf.protected);
    expect(safe.single.item.id, '2');
    expect(safe.single.guards, [Guard.document]);
    expect(await notedWords(phone), hasLength(1), reason: 'the screenshot');
  });

  test('what is erased is overwritten in the file', () async {
    final phone = FakePhone({1: FakeImage(words: 'Good Morning Zanzibar')});
    addTearDown(phone.throwAway);
    final engine = phone.engine();
    await engine.scan().drain<void>();
    expect(holds(rawFiles(phone), 'Zanzibar'), isTrue);
    phone.images.clear();
    await engine.scan().drain<void>();
    expect(holds(rawFiles(phone), 'Zanzibar'), isFalse);
  });
}
