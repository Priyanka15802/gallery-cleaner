import 'package:engine/src/videos/video_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(sqfliteFfiInit);

  test('a list made before own folders counted is judged at once', () async {
    final db = await databaseFactoryFfiNoIsolate.openDatabase(
      inMemoryDatabasePath,
    );
    addTearDown(db.close);
    await db.execute('CREATE TABLE kept (id TEXT, name TEXT, bytes INTEGER)');
    await db.execute(
      'CREATE TABLE brought_back (id TEXT, name TEXT, bytes INTEGER)',
    );
    await db.execute('CREATE TABLE bin (id TEXT, moved INTEGER)');
    await db.execute('''
      CREATE TABLE videos (
        id TEXT PRIMARY KEY, folder TEXT NOT NULL, name TEXT NOT NULL,
        source TEXT NOT NULL, bytes INTEGER NOT NULL, width INTEGER NOT NULL,
        height INTEGER NOT NULL, added_at INTEGER NOT NULL,
        changed_at INTEGER NOT NULL, favourite INTEGER NOT NULL,
        content_key TEXT
      )''');
    for (final (id, folder) in [
      ('chat', 'WhatsApp/Media/WhatsApp Video/'),
      ('filed', 'Movies/Wedding/'),
    ]) {
      await db.insert('videos', {
        'id': id,
        'folder': folder,
        'name': 'VID-20260601-WA0001.mp4',
        'source': 'whatsapp',
        'bytes': 5000,
        'width': 640,
        'height': 480,
        'added_at': 0,
        'changed_at': 0,
        'favourite': 0,
        'content_key': 'wedding',
      });
    }

    await VideoStore.create(db);
    await VideoStore.create(db);
    final all = {
      for (final video in await VideoStore(db).all()) video.item.id: video,
    };
    expect(all['filed']!.isInOwnAlbum, isTrue);
    expect(all['chat']!.isInOwnAlbum, isFalse);
    expect(all['chat']!.contentKey, 'wedding', reason: 'not compared again');
  });
}
