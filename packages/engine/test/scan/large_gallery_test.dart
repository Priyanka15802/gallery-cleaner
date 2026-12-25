import 'package:contracts/contracts.dart';
import 'package:engine/src/rules/decision_rules.dart';
import 'package:engine/src/scan/scan_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../rules/read_rule_book.dart';
import 'fake_phone.dart';

/// On the owner's phone, with 32,000 images, the search became slow. For every
/// image that it read, the database went through the whole gallery.
void main() {
  setUpAll(sqfliteFfiInit);

  late FakePhone phone;
  late String path;
  setUp(() {
    phone = FakePhone({});
    path = '${phone.folder.path}/large.db';
  });
  tearDown(() => phone.throwAway());

  Future<ScanStore> open() => ScanStore.open(
    databaseFactoryFfiNoIsolate,
    path,
    DecisionRules(readRuleBook()),
  );

  /// The same file without our code in between.
  Future<Database> openRaw() => databaseFactoryFfiNoIsolate.openDatabase(
    path,
    options: OpenDatabaseOptions(singleInstance: false),
  );

  Future<List<Object?>> column(Database db, String question) async => [
    for (final row in await db.rawQuery(question)) row.values.last,
  ];

  const indexesQuestion =
      "SELECT name FROM sqlite_master WHERE type = 'index' "
      "AND tbl_name = 'images' AND sql IS NOT NULL";
  const indexes = ['progress_by_id', 'on_shelf', 'in_group', 'same_file'];

  test('what is asked for every image does not read the gallery', () async {
    await (await open()).close();
    final db = await openRaw();
    addTearDown(db.close);

    // Columns of the answer: id, parent, notused, detail.
    final equalFile = await column(
      db,
      "EXPLAIN QUERY PLAN SELECT 1 FROM images k "
      "WHERE k.content_key = 'a' AND k.id <> '1'",
    );
    expect(equalFile.join('\n'), contains('INDEX same_file'));

    final progress = await column(
      db,
      'EXPLAIN QUERY PLAN SELECT count(*), sum(finished = 1 OR tries >= 3), '
      'sum(ticked), sum(ticked * bytes) FROM images '
      'WHERE id NOT IN (SELECT id FROM bin WHERE moved = 1)',
    );
    expect(progress.join('\n'), contains('COVERING INDEX progress_by_id'));
  });

  test('an update brings the indexes and keeps a search that is halfway', () async {
    await (await open()).close();
    final older = await openRaw();
    // As in the test builds until 25 December 2026, 3:32 pm.
    await older.execute('DROP INDEX same_file');
    await older.execute('DROP INDEX progress_by_id');
    await older.execute(
      'CREATE INDEX progress ON images (finished, tries, ticked, bytes)',
    );
    for (var id = 1; id <= 3; id++) {
      await older.insert('images', {
        'id': '$id',
        'folder': 'WhatsApp Images',
        'name': 'image-$id.jpg',
        'source': MediaSource.whatsapp.name,
        'bytes': 1000,
        'width': 100,
        'height': 100,
        'added_at': id,
        'changed_at': id,
        'favourite': 0,
        'own_album': 0,
        'listing': 1,
        'finished': id < 3 ? 1 : 0,
      });
    }
    await older.close();

    final store = await open();
    final progress = await store.progress(ScanStage.reading);
    await store.close();
    expect((progress.done, progress.total), (2, 3));

    final updated = await openRaw();
    addTearDown(updated.close);
    expect(await column(updated, indexesQuestion), unorderedEquals(indexes));
  });
}
