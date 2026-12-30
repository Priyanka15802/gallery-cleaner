import 'package:contracts/contracts.dart';
import 'package:sqflite/sqflite.dart';

import '../gallery/gallery_reader.dart';
import '../gallery/media_source.dart';
import '../scan/scan_store.dart';
import '../scan/year_count.dart';
import 'video_findings.dart';

/// What is remembered about videos, in the same database as the images, so
/// that both share the bin and Keep. Open it through `ScanStore.videos`.
final class VideoStore {
  VideoStore(this._db);

  final Database _db;

  /// Has no part in `ScanStore.version`: a new table does not make anyone read
  /// their images again.
  static Future<void> create(Database db) async {
    await db.execute('''
    CREATE TABLE IF NOT EXISTS videos (
      id TEXT PRIMARY KEY,
      folder TEXT NOT NULL,
      name TEXT NOT NULL,
      source TEXT NOT NULL,
      bytes INTEGER NOT NULL,
      width INTEGER NOT NULL,
      height INTEGER NOT NULL,
      added_at INTEGER NOT NULL,
      changed_at INTEGER NOT NULL,
      favourite INTEGER NOT NULL,
      content_key TEXT,
      own_album INTEGER NOT NULL DEFAULT 0,
      greeting TEXT,
      seen_by INTEGER NOT NULL DEFAULT 0,
      tries INTEGER NOT NULL DEFAULT 0
    )''');
    await _addOwnAlbum(db);
    await _addGreeting(db);
  }

  /// Raise it when `VideoLook` becomes better, and every video from a chat is
  /// looked at again. Better rules for images do that too.
  static const int _look = 1;
  static const int _seenBy = ScanStore.version * 1000 + _look;

  /// So many times a video is opened that never gives an answer.
  static const int _mostTries = 3;

  /// Tables made before 30 December 2026 lack these columns.
  static Future<void> _addGreeting(Database db) async {
    final columns = await db.rawQuery('PRAGMA table_info(videos)');
    if (columns.any((column) => column['name'] == 'seen_by')) return;
    await db.transaction((txn) async {
      await txn.execute('ALTER TABLE videos ADD COLUMN greeting TEXT');
      for (final column in const <String>['seen_by', 'tries']) {
        await txn.execute(
          'ALTER TABLE videos ADD COLUMN $column INTEGER NOT NULL DEFAULT 0',
        );
      }
    });
  }

  /// Tables made before 26 December 2026 lack this column. The folders are
  /// judged at once. Which iPhone albums a video is in, only the next listing
  /// can say.
  static Future<void> _addOwnAlbum(Database db) async {
    final columns = await db.rawQuery('PRAGMA table_info(videos)');
    if (columns.any((column) => column['name'] == 'own_album')) return;
    await db.transaction((txn) async {
      await txn.execute(
        'ALTER TABLE videos ADD COLUMN own_album INTEGER NOT NULL DEFAULT 0',
      );
      final rows = await txn.query('videos', columns: ['id', 'folder', 'name']);
      for (final row in rows) {
        final isOwn = isInOwnFolder(
          folder: row['folder']! as String,
          name: row['name']! as String,
        );
        if (!isOwn) continue;
        await txn.update(
          'videos',
          {'own_album': 1},
          where: 'id = ?',
          whereArgs: [row['id']],
        );
      }
    });
  }

  /// Replaces the list. Content keys of files that did not change stay, and so
  /// do videos in the bin, because they may come back.
  Future<void> saveListing(List<GalleryImage> videos) =>
      _db.transaction((txn) async {
        final known = <Object?, Map<String, Object?>>{
          for (final row in await txn.query('videos')) row['id']: row,
        };
        final batch = txn.batch()
          ..delete('videos', where: 'id NOT IN (SELECT id FROM bin)');
        for (final video in videos) {
          final item = video.item;
          final old = known[item.id];
          final changedAt = video.changedAt.millisecondsSinceEpoch;
          final isSame =
              old != null &&
              old['folder'] == video.folder &&
              old['name'] == video.name &&
              old['bytes'] == item.bytes &&
              old['changed_at'] == changedAt;
          batch.insert('videos', {
            'id': item.id,
            'folder': video.folder,
            'name': video.name,
            'source': item.source.name,
            'bytes': item.bytes,
            'width': item.width,
            'height': item.height,
            'added_at': cameAt(
              name: video.name,
              addedAt: item.addedAt,
            ).millisecondsSinceEpoch,
            'changed_at': changedAt,
            'favourite': video.isFavourite ? 1 : 0,
            'own_album': video.isInOwnAlbum ? 1 : 0,
            'content_key': isSame ? old['content_key'] : null,
            'greeting': isSame ? old['greeting'] : null,
            'seen_by': isSame ? old['seen_by'] : 0,
            'tries': isSame ? old['tries'] : 0,
          }, conflictAlgorithm: ConflictAlgorithm.replace);
        }
        await batch.commit(noResult: true);
      });

  Future<void> saveContentKey(String id, String key) => _db.update(
    'videos',
    {'content_key': key},
    where: 'id = ?',
    whereArgs: [id],
  );

  /// Before its still pictures are opened. A video that closes the app is then
  /// left alone after a few times.
  Future<void> startLook(String id) => _db.rawUpdate(
    // Tries with an older look do not count.
    'UPDATE videos SET tries = CASE WHEN seen_by IN (0, ?) THEN tries + 1 '
    'ELSE 1 END, seen_by = 0 WHERE id = ?',
    [_seenBy, id],
  );

  /// It was not the video's fault that there is no answer.
  Future<void> giveBackLook(String id) => _db.rawUpdate(
    'UPDATE videos SET tries = MAX(tries - 1, 0) WHERE id = ?',
    [id],
  );

  /// The answer holds for every copy with the same bytes.
  Future<void> saveLook(String id, Reason? greeting) => _db.rawUpdate(
    'UPDATE videos SET greeting = ?, seen_by = ?, tries = 0 WHERE id = ? OR '
    'content_key = (SELECT content_key FROM videos WHERE id = ?)',
    [greeting?.name, _seenBy, id, id],
  );

  /// Every video in the gallery, without those in the bin.
  Future<List<VideoFacts>> all() async => <VideoFacts>[
    for (final row in await _db.rawQuery('''
      SELECT *,
        EXISTS (SELECT 1 FROM kept WHERE kept.id = v.id) OR
        EXISTS (SELECT 1 FROM kept WHERE v.bytes > 0
          AND kept.name = v.name AND kept.bytes = v.bytes) AS is_kept,
        EXISTS (SELECT 1 FROM brought_back b WHERE b.id = v.id OR (v.bytes > 0
          AND b.name = v.name AND b.bytes = v.bytes)) AS was_brought_back
      FROM videos v WHERE id NOT IN (SELECT id FROM bin WHERE moved = 1)'''))
      VideoFacts(
        isFavourite: row['favourite'] == 1,
        isInOwnAlbum: row['own_album'] == 1,
        isKept: row['is_kept'] == 1,
        wasBroughtBack: row['was_brought_back'] == 1,
        contentKey: row['content_key'] as String?,
        greeting: row['seen_by'] == _seenBy && row['greeting'] != null
            ? Reason.values.byName(row['greeting']! as String)
            : null,
        wasSeen:
            row['seen_by'] == _seenBy ||
            row['seen_by'] == 0 && (row['tries']! as int) >= _mostTries,
        item: MediaItem(
          id: row['id']! as String,
          source: MediaSource.values.byName(row['source']! as String),
          bytes: row['bytes']! as int,
          width: row['width']! as int,
          height: row['height']! as int,
          addedAt: DateTime.fromMillisecondsSinceEpoch(row['added_at']! as int),
          isVideo: true,
        ),
      ),
  ];

  /// Whether we moved, or asked to move, any video to the bin.
  Future<bool> anyInBin() async => (await _db.rawQuery(
    'SELECT 1 FROM videos WHERE id IN (SELECT id FROM bin) LIMIT 1',
  )).isNotEmpty;
}
