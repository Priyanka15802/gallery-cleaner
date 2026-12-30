import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Takes out what version 9 has added to the table of images.
Future<void> forgetScreenshots(Database db) async {
  await db.execute('DROP INDEX IF EXISTS screenshots');
  await db.execute('ALTER TABLE images DROP COLUMN offered');
}

/// Takes out what version 13 has added, and puts back what it replaced. Call it
/// before the others.
Future<void> forgetArrivals(Database db) async {
  await db.execute('DROP INDEX IF EXISTS posters');
  await db.execute('DROP INDEX IF EXISTS news');
  await db.execute('DROP INDEX screenshots');
  await db.execute('DROP INDEX on_shelf');
  await db.execute('ALTER TABLE images DROP COLUMN arrived_at');
  await db.execute(
    'CREATE INDEX on_shelf ON images (shelf, added_at, id, bytes, ticked)',
  );
  await db.execute(
    'CREATE INDEX screenshots ON images '
    '(source, offered, added_at, id, bytes, shelf, finished)',
  );
}
