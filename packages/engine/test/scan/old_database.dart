import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Takes out what version 9 has added to the table of images.
Future<void> forgetScreenshots(Database db) async {
  await db.execute('DROP INDEX screenshots');
  await db.execute('ALTER TABLE images DROP COLUMN offered');
}
