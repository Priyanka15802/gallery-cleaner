import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:contracts/contracts.dart';
import 'package:sqflite/sqflite.dart';

import '../alike/own_photo_store.dart';
import '../bin/phone_bin.dart' show ListedFile;
import '../gallery/gallery_reader.dart';
import '../guards/image_look.dart';
import '../guards/safety_facts.dart';
import '../guards/safety_messages.g.dart';
import '../memories/own_photos.dart';
import '../news/news_rules.dart';
import '../posters/poster_rules.dart';
import '../repeats/image_fingerprint.dart';
import '../rules/decision_rules.dart';
import '../rules/why_not.dart';
import '../videos/video_store.dart';
import 'reading_order.dart';
import 'second_reading.dart';
import 'tick_tally.dart';
import 'year_count.dart';

/// An image's place among its copies.
typedef CopyPlace = ({String group, bool isBest, bool sameBytes});

/// What the rules say of an image, and the reading that decided it.
typedef _Judged = ({Finding? finding, ImageFacts by});

/// Enough to recognise a file, also when the phone has numbered it anew.
typedef SavedFile = ({String id, String name, int bytes});

/// What opening one image told us.
final class ImageReading {
  const ImageReading({
    required this.id,
    required this.text,
    required this.safety,
    required this.isFavourite,
    this.readings = const <AgainWords>[],
    this.fingerprint,
    this.bytes,
    this.contentKey,
  });

  final String id;

  /// Null when it was not read, because the image is safe without it.
  final String? text;
  final SafetyFacts safety;

  /// When [text] is what a second reading found: every reading, also that one,
  /// the first one first. Empty otherwise. See [SecondReading.judge].
  final List<AgainWords> readings;
  final bool isFavourite;
  final ImageFingerprint? fingerprint;

  /// Null when the list has said it already, or when it is not known.
  final int? bytes;
  final String? contentKey;

  /// The same reading after the second look for people.
  ImageReading after(CloserLook look) => ImageReading(
    id: id,
    text: text,
    safety: safety.after(look),
    readings: readings,
    isFavourite: isFavourite,
    fingerprint: fingerprint,
    bytes: bytes,
    contentKey: contentKey,
  );
}

/// Images that wait to be opened, in this order.
final class ToOpen {
  ToOpen._(Iterable<String> ids, Map<String, int> tries)
    : sure = <String>[
        for (final id in ids)
          if (tries[id] == 0) id,
      ],
      doubtful = <String>[
        // Those with fewer tries first. So none has its last one because the
        // app was closed again and again while the same image was open.
        for (var n = 1; n < ScanStore._maxTries; n++)
          for (final id in ids)
            if (tries[id] == n) id,
      ];

  const ToOpen._of(this.sure, this.doubtful);

  static const ToOpen nothing = ToOpen._of(<String>[], <String>[]);

  final List<String> sure;

  /// An earlier scan began with these and did not finish them. Mostly somebody
  /// closed the app, or the phone was full, but one of them may have brought the
  /// app down. Open them one by one, so that the others are not blamed for it.
  final List<String> doubtful;

  bool get isEmpty => sure.isEmpty && doubtful.isEmpty;

  ToOpen get withoutDoubtful => ToOpen._of(sure, const <String>[]);

  ToOpen where(bool Function(String id) test) =>
      ToOpen._of(sure.where(test).toList(), doubtful.where(test).toList());
}

/// What the scan remembers, in a database on the phone.
///
/// Every change to an image and the finding that follows from it are saved
/// together, so the app can be closed at any moment.
final class ScanStore {
  ScanStore._(this._db, this._rules, this._now)
    : _posters = PosterRules(_rules),
      _news = NewsRules(_rules);

  /// Raise it when the tables change, or when the rules or readers become
  /// better and every image should be looked at again. For better rules alone,
  /// call [_judgeWordsAgain]. What the person kept and what is in the bin are never
  /// forgotten by this.
  static const int version = 20;

  /// From here on the results are kept and only judged again.
  static const int _sameTables = 4;

  /// From here on the table says who had a second look.
  static const int _lookedTwice = 5;

  /// From here on that look finds small heads and people on panoramas, and a
  /// copy is not ticked when another copy shows people.
  static const int _looksCloser = 8;

  /// From here on the table says which screenshots may be offered.
  static const int _knowsScreenshots = 9;

  /// From here on a screenshot is offered only after the careful look for people,
  /// and when no writing was seen on it that the phone could not read.
  static const int _readsScreenshots = 11;

  /// From here on an image that was read has no tries, and those that were only
  /// open together with others when the app was closed are not left out.
  static const int _countsTries = 12;

  /// From here on the table says when an image came, also after a move to a new
  /// phone, and the rules go by that day.
  static const int _knowsArrival = 13;

  /// From here on a weather page or a cricket score on a screenshot is no paper.
  static const int _knowsWeather = 14;

  /// From here on the rules know what they know today. Raise it together with
  /// [version] when only they are better. At 15 sayings and birthday cards with a
  /// name went to their shelves, and at 16 plain sayings, anniversaries and
  /// wishes for a day of the week were ticked (C38), and at 18 no saying of
  /// faith is ticked any more, in Latin letters too (C49), and at 20 "Tick all"
  /// takes none either, nor one among posters and news (B81).
  static const int _knowsTheRules = 20;

  /// From here on the table says from which day an image stands among the
  /// posters.
  static const int _knowsPosters = 17;

  /// From here on the table says from which day an image stands among news,
  /// tips and messages (C51).
  static const int _knowsNews = 19;

  /// An image that could not be read this many times is left alone until a
  /// fresh scan, so that a damaged one cannot stop the scan every time.
  static const int _maxTries = 3;

  static Future<ScanStore> open(
    DatabaseFactory factory,
    String path,
    DecisionRules rules, {
    DateTime Function() now = DateTime.now,
  }) async {
    final db = await factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: version,
        // What we erase is overwritten, not only marked as free.
        onConfigure: (db) => db.rawQuery('PRAGMA secure_delete = ON'),
        onCreate: (db, _) async {
          await db.execute(
            'CREATE TABLE kept (id TEXT PRIMARY KEY, name TEXT, bytes INTEGER)',
          );
          await db.execute('CREATE INDEX kept_by_name ON kept (name, bytes)');
          await _createBin(db);
          await _createResults(db);
        },
        onUpgrade: (db, before, _) async {
          if (before < _sameTables) return _startAgain(db);
          await switch (before) {
            < _lookedTwice => _judgeAgain(db),
            < _looksCloser => _lookAgain(db),
            _ => Future<void>.value(),
          };
          if (before < _knowsArrival) await _addArrival(db);
          if (before < _knowsScreenshots) await _addOffered(db);
          if (before < _knowsArrival) {
            await db.execute('DROP INDEX IF EXISTS screenshots');
            await db.execute(_screenshotIndex);
          }
          if (before < _knowsTheRules) await _judgeWordsAgain(db);
          if (before < _readsScreenshots) {
            await _readScreenshotsAgain(
              db,
              // Before that nobody had asked which ones may be offered.
              before >= _knowsScreenshots ? 'offered = 1' : 'shelf IS NULL',
            );
          }
          if (before < _knowsWeather) {
            // Of a paper only the first words were read. What comes after them
            // may matter, so the saved words are not enough here.
            await _readScreenshotsAgain(
              db,
              "shelf = '${Shelf.protected.name}'",
            );
          }
          if (before < _knowsPosters) await _addPosters(db);
          if (before < _knowsNews) await _addNews(db);
          // Some were left out only because the app had been closed a few times.
          if (before < _countsTries) {
            await db.rawUpdate('UPDATE images SET tries = 0 WHERE tries > 0');
          }
        },
        onDowngrade: (db, _, _) => _startAgain(db),
        onOpen: (db) async {
          await VideoStore.create(db);
          await OwnPhotoStore.create(db);
          await _createKeptLooks(db);
          await _createBroughtBack(db);
          await _createPlaces(db);
          await _createYear(db);
          await _addReadings(db);
          await db.execute(
            'CREATE INDEX IF NOT EXISTS posters ON images '
            '(poster_from, arrived_at, id, bytes, shelf)',
          );
          await db.execute(
            'CREATE INDEX IF NOT EXISTS news ON images '
            '(news_from, arrived_at, id, bytes, shelf)',
          );
        },
      ),
    );
    final store = ScanStore._(db, rules, now);
    await store._holdBack();
    await store.letPostersGo();
    return store;
  }

  /// Until version 5 a small face did not stop a tick, and nobody looked twice.
  /// So every tick goes at once, and what was read and seen is judged again.
  /// The next scan looks closer and gives most ticks back.
  static Future<void> _judgeAgain(Database db) async {
    await db.execute(
      'ALTER TABLE images ADD COLUMN second_look INTEGER NOT NULL DEFAULT 0',
    );
    await db.execute(_secondLookIndex);
    await db.rawUpdate(
      '''
      UPDATE images SET second_look = $_toJudge, ticked = 0,
        confidence = min(confidence, ?)
      WHERE shelf IS NOT NULL AND shelf <> '${Shelf.protected.name}' ''',
      [Finding.tickFrom - 5],
    );
  }

  /// The second look was too weak, so nobody has had it. Every tick goes at
  /// once, and the next scan gives most of them back after a better look. What
  /// the first one found still counts. No image is opened to be read again.
  static Future<void> _lookAgain(Database db) => db.execute('''
    UPDATE images SET second_look = $_toJudge,
      safety = replace(safety, '"twice":true', '"twice":false')
    WHERE safety IS NOT NULL''');

  static Future<void> _addOffered(Database db) async {
    await db.execute(
      'ALTER TABLE images ADD COLUMN offered INTEGER NOT NULL DEFAULT 0',
    );
  }

  /// Every reading of an image that got its words from a second one, beside
  /// `words`. Has no part in [version], because what was read before has none.
  static Future<void> _addReadings(Database db) async {
    final columns = await db.rawQuery('PRAGMA table_info(images)');
    if (columns.any((column) => column['name'] == 'readings')) return;
    await db.execute('ALTER TABLE images ADD COLUMN readings TEXT');
  }

  /// The words of what was read are judged again, and nothing is opened for it.
  /// Of a paper none were saved, so a poster that was taken for one before stays
  /// on Kept safe.
  static Future<void> _addPosters(Database db) async {
    final columns = await db.rawQuery('PRAGMA table_info(images)');
    if (!columns.any((c) => c['name'] == 'poster_from')) {
      await db.execute('ALTER TABLE images ADD COLUMN poster_from INTEGER');
    }
    await db.rawUpdate('''
      UPDATE images SET second_look = $_toJudge
      WHERE $_isFromChat AND safety IS NOT NULL AND words IS NOT NULL''');
  }

  /// As for the posters: what was read is judged again, and nothing is opened.
  /// A cutting that an earlier version took for a paper stays on Kept safe.
  static Future<void> _addNews(Database db) async {
    final columns = await db.rawQuery('PRAGMA table_info(images)');
    if (!columns.any((c) => c['name'] == 'news_from')) {
      await db.execute('ALTER TABLE images ADD COLUMN news_from INTEGER');
    }
    await db.rawUpdate('''
      UPDATE images SET second_look = $_toJudge
      WHERE $_isFromChat AND safety IS NOT NULL AND words IS NOT NULL''');
  }

  static final String _isFromChat =
      "source IN ('${MediaSource.whatsapp.name}', "
      "'${MediaSource.whatsappBusiness.name}', '${MediaSource.telegram.name}')";

  /// Only images whose name says another day than the phone are judged again,
  /// from what was read and seen. None is opened.
  static Future<void> _addArrival(Database db) async {
    await db.execute(
      'ALTER TABLE images ADD COLUMN arrived_at INTEGER NOT NULL DEFAULT 0',
    );
    await db.execute('UPDATE images SET arrived_at = added_at');
    await db.execute('DROP INDEX IF EXISTS on_shelf');
    await db.execute(_shelfIndex);
    var after = 0;
    while (true) {
      // In parts, because an Android cursor holds only two megabytes.
      final rows = await db.query(
        'images',
        columns: ['rowid AS place', 'name', 'added_at'],
        where: "rowid > ? AND name GLOB '*20[0-9][0-9]*'",
        whereArgs: [after],
        orderBy: 'rowid',
        limit: 2000,
      );
      if (rows.isEmpty) return;
      final batch = db.batch();
      for (final row in rows) {
        final addedAt = row['added_at']! as int;
        final arrivedAt = cameAt(
          name: row['name']! as String,
          addedAt: DateTime.fromMillisecondsSinceEpoch(addedAt),
        ).millisecondsSinceEpoch;
        if (arrivedAt == addedAt) continue;
        batch.rawUpdate(
          '''
          UPDATE images SET arrived_at = ?, second_look =
            CASE WHEN safety IS NULL THEN second_look ELSE $_toJudge END
          WHERE rowid = ?''',
          [arrivedAt, row['place']],
        );
      }
      await batch.commit(noResult: true);
      after = rows.last['place']! as int;
    }
  }

  /// Nobody has written down whether something on a screenshot could not be read.
  /// So the next search opens those again that would be offered, or that are on no
  /// shelf when that is not known. Until then none of them is offered. Those on
  /// Kept safe stay there until they are read.
  static Future<void> _readScreenshotsAgain(Database db, String which) =>
      db.rawUpdate('''
    UPDATE images SET finished = 0, tries = 0, words = NULL, safety = NULL,
      offered = 0, second_look = 0
    WHERE source = '${MediaSource.screenshot.name}' AND safety IS NOT NULL
      AND $which''');

  /// Only the rules are better. What was read and seen still counts, so no image
  /// is opened, and a tick that they no longer give goes at once.
  static Future<void> _judgeWordsAgain(Database db) => db.execute(
    'UPDATE images SET second_look = $_toJudge WHERE safety IS NOT NULL',
  );

  /// Holds every column that the questions about screenshots need.
  static const String _screenshotIndex =
      'CREATE INDEX screenshots ON images '
      '(source, offered, arrived_at, id, bytes, shelf, finished)';

  /// The same for the questions about a shelf.
  static const String _shelfIndex =
      'CREATE INDEX on_shelf ON images (shelf, arrived_at, id, bytes, ticked)';

  static const String _secondLookIndex =
      'CREATE INDEX waiting ON images (second_look, added_at)';

  /// Values of `second_look`. Zero when there is nothing to do.
  static const int _isWaiting = 1;
  static const int _toJudge = 2;

  /// This image is done, but the copy that stays needs a look for its sake.
  static const int _waitsForBest = 3;

  /// Somebody is on it. Written by [_safetyToJson].
  static const String _showsPeople =
      """(safety LIKE '%"person":true%' OR safety LIKE '%"faces":[[%')""";

  /// Judging a large gallery again takes a slow phone half a minute, and nobody
  /// should wait for that before a screen. So the search does it, with
  /// [judgeMore]. Until then none of these has a tick or is offered, also not
  /// among the posters or the news.
  Future<void> _holdBack() => _db.rawUpdate(
    '''
    UPDATE images SET ticked = 0, offered = 0, confidence = min(confidence, ?),
      poster_from = NULL, news_from = NULL
    WHERE second_look = $_toJudge AND (ticked = 1 OR offered = 1
      OR poster_from IS NOT NULL OR news_from IS NOT NULL)''',
    // A finding is ticked by how sure it is, not by the column.
    [Finding.tickFrom - 5],
  );

  /// Judges some images again that an update has left to do, the newest first,
  /// from what was read and seen. None is opened. False when none is left. Goes
  /// on where it was if the app was closed meanwhile.
  Future<bool> judgeMore() async {
    final rows = await _db.query(
      'images',
      columns: ['id'],
      where: 'second_look = $_toJudge',
      orderBy: 'added_at DESC',
      // Few, because the rules run on the screen's own thread.
      limit: 50,
    );
    if (rows.isEmpty) return false;
    await _db.transaction(
      (txn) => _decide(txn, [for (final row in rows) row['id']! as String]),
    );
    return true;
  }

  /// What we moved to the phone's bin. While `moved` is 0, the person has only
  /// been asked.
  static Future<void> _createBin(Database db) => db.execute('''
    CREATE TABLE IF NOT EXISTS bin (
      id TEXT PRIMARY KEY,
      name TEXT NOT NULL,
      bytes INTEGER NOT NULL,
      asked_at INTEGER NOT NULL,
      moved INTEGER NOT NULL DEFAULT 0
    )''');

  /// What the images that the person kept look like, so that a copy that
  /// arrives later is recognised, also when the kept one has left the gallery.
  /// Like `kept`, it stays when [version] goes up.
  static Future<void> _createKeptLooks(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS kept_looks (
        id TEXT NOT NULL,
        hash INTEGER NOT NULL,
        colours BLOB NOT NULL,
        aspect_ratio REAL NOT NULL,
        PRIMARY KEY (id, hash)
      )''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS same_content ON images (content_key)',
    );
  }

  /// What the person took out of the bin, here or in another app. We never tick
  /// it for them again. Like `kept`, it stays when [version] goes up.
  static Future<void> _createBroughtBack(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS brought_back (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        bytes INTEGER NOT NULL
      )''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS brought_back_by_name '
      'ON brought_back (name, bytes)',
    );
  }

  /// Holds all that [spaceBySource] asks for, so that it does not read past the
  /// words of every image. Has no part in [version], because no image has to be
  /// judged again for it.
  static Future<void> _createPlaces(Database db) => db.execute(
    'CREATE INDEX IF NOT EXISTS by_place ON images (source, id, bytes)',
  );

  /// What [year] needs beyond `images`. Has no part in [version] either.
  static Future<void> _createYear(Database db) async {
    // The forwards that we moved to the bin. The id is there only while an
    // image is in it, because it may come back. Once it has left the phone,
    // only its kind and the day it came remain, as 20261223.
    await db.execute('''
      CREATE TABLE IF NOT EXISTS binned_forwards (
        id TEXT UNIQUE,
        shelf TEXT NOT NULL,
        day INTEGER NOT NULL,
        day_is_sure INTEGER NOT NULL,
        festival_key TEXT
      )''');
    // The minutes in which many images were added. Kept, because a minute has
    // fewer images left after a clean.
    await db.execute(
      'CREATE TABLE IF NOT EXISTS crowded_minutes (minute INTEGER PRIMARY KEY)',
    );
    // Has a row once a search has reached its end.
    await db.execute(
      'CREATE TABLE IF NOT EXISTS finished_search (one INTEGER PRIMARY KEY)',
    );
  }

  /// Whether the person kept this row of `images`.
  static String _isKept(String image) => _isIn('kept', image);

  /// By name and size too, because a phone can number its images anew.
  static String _isIn(String table, String image) =>
      '''
      (EXISTS (SELECT 1 FROM $table WHERE $table.id = $image.id) OR
      EXISTS (SELECT 1 FROM $table WHERE $image.bytes > 0
        AND $table.name = $image.name AND $table.bytes = $image.bytes))''';

  /// Images in the bin are on no shelf and are not scanned.
  static const String _notInBin =
      'id NOT IN (SELECT id FROM bin WHERE moved = 1)';

  static Future<void> _startAgain(Database db) async {
    await _createBin(db);
    await db.execute('DROP TABLE IF EXISTS images');
    await db.execute('DROP TABLE IF EXISTS prints');
    await db.execute('DROP TABLE IF EXISTS finished_search');
    await _createResults(db);
  }

  static Future<void> _createResults(Database db) async {
    await db.execute('''
      CREATE TABLE images (
        id TEXT PRIMARY KEY,
        folder TEXT NOT NULL,
        name TEXT NOT NULL,
        source TEXT NOT NULL,
        bytes INTEGER NOT NULL,
        width INTEGER NOT NULL,
        height INTEGER NOT NULL,
        added_at INTEGER NOT NULL,
        arrived_at INTEGER NOT NULL,
        changed_at INTEGER NOT NULL,
        favourite INTEGER NOT NULL,
        own_album INTEGER NOT NULL,
        listing INTEGER NOT NULL,
        content_key TEXT,
        finished INTEGER NOT NULL DEFAULT 0,
        tries INTEGER NOT NULL DEFAULT 0,
        words TEXT,
        safety TEXT,
        copy_group TEXT,
        best_copy INTEGER NOT NULL DEFAULT 0,
        same_bytes INTEGER NOT NULL DEFAULT 0,
        shelf TEXT,
        confidence INTEGER,
        reasons TEXT,
        guards TEXT,
        festival_key TEXT,
        ticked INTEGER NOT NULL DEFAULT 0,
        second_look INTEGER NOT NULL DEFAULT 0,
        offered INTEGER NOT NULL DEFAULT 0,
        poster_from INTEGER,
        news_from INTEGER
      )''');
    await db.execute(_secondLookIndex);
    await db.execute(_screenshotIndex);
    // These hold every column their question needs, so that the words are not
    // read each time.
    await db.execute(
      'CREATE INDEX progress ON images (finished, tries, ticked, bytes)',
    );
    await db.execute(_shelfIndex);
    await db.execute('CREATE INDEX in_group ON images (copy_group)');
    await db.execute('''
      CREATE TABLE prints (
        id TEXT PRIMARY KEY,
        hash INTEGER NOT NULL,
        colours BLOB NOT NULL,
        aspect_ratio REAL NOT NULL
      )''');
  }

  final Database _db;
  final DecisionRules _rules;
  final PosterRules _posters;
  final NewsRules _news;
  final DateTime Function() _now;
  DecisionRules get rules => _rules;

  /// Everything in `kept_looks`. Null until it is needed.
  List<ImageFingerprint>? _keptLooks;

  late final VideoStore videos = VideoStore(_db);
  late final OwnPhotoStore ownShots = OwnPhotoStore(_db);

  Future<void> close() => _db.close();

  // Listing.

  /// The number for a new listing, higher than any before.
  Future<int> nextListing() async =>
      1 + _int(await _db.rawQuery('SELECT max(listing) AS n FROM images'), 'n');

  /// See [KnownImages].
  Future<Map<String, ({String name, DateTime changedAt})>> known(
    List<String> ids,
  ) async => {
    for (final part in _parts(ids))
      for (final row in await _db.query(
        'images',
        columns: ['id', 'name', 'changed_at'],
        where: 'id IN (${_marks(part)})',
        whereArgs: part,
      ))
        row['id']! as String: (
          name: row['name']! as String,
          changedAt: DateTime.fromMillisecondsSinceEpoch(
            row['changed_at']! as int,
          ),
        ),
  };

  /// Adds new images and forgets what was known about changed ones.
  Future<void> addListed(List<GalleryImage> page, int listing) =>
      _db.transaction((txn) async {
        final known = <String, Map<String, Object?>>{};
        for (final ids in _parts(page.map((i) => i.item.id).toList())) {
          final rows = await txn.query(
            'images',
            columns: [
              'id',
              'folder',
              'name',
              'bytes',
              'changed_at',
              'favourite',
              'own_album',
            ],
            where: 'id IN (${_marks(ids)})',
            whereArgs: ids,
          );
          for (final row in rows) {
            known[row['id']! as String] = row;
          }
        }
        final batch = txn.batch();
        final toDecide = <String>[];
        final same = <String>[];
        for (final image in page) {
          final item = image.item;
          final old = known[item.id];
          final changedAt = image.changedAt.millisecondsSinceEpoch;
          final favourite = image.isFavourite ? 1 : 0;
          final ownAlbum = image.isInOwnAlbum ? 1 : 0;
          final isSame =
              old != null &&
              old['folder'] == image.folder &&
              old['name'] == image.name &&
              // Zero when the phone's list does not know. Opening it told us.
              (item.bytes == 0 || old['bytes'] == item.bytes) &&
              old['changed_at'] == changedAt;
          if (isSame) {
            same.add(item.id);
            if (old['favourite'] != favourite || old['own_album'] != ownAlbum) {
              batch.update(
                'images',
                {'favourite': favourite, 'own_album': ownAlbum},
                where: 'id = ?',
                whereArgs: [item.id],
              );
              toDecide.add(item.id);
            }
            continue;
          }
          toDecide.add(item.id);
          batch
            ..delete('prints', where: 'id = ?', whereArgs: [item.id])
            ..insert('images', {
              'id': item.id,
              'folder': image.folder,
              'name': image.name,
              'source': item.source.name,
              'bytes': item.bytes,
              'width': item.width,
              'height': item.height,
              'added_at': item.addedAt.millisecondsSinceEpoch,
              'arrived_at': cameAt(
                name: image.name,
                addedAt: item.addedAt,
              ).millisecondsSinceEpoch,
              'changed_at': changedAt,
              'favourite': favourite,
              'own_album': ownAlbum,
              'listing': listing,
              // The person's own photos are safe without being opened.
              'finished': item.source == MediaSource.camera ? 1 : 0,
            }, conflictAlgorithm: ConflictAlgorithm.replace);
        }
        for (final ids in _parts(same)) {
          batch.rawUpdate(
            'UPDATE images SET listing = ? WHERE id IN (${_marks(ids)})',
            [listing, ...ids],
          );
        }
        await batch.commit(noResult: true);
        await _decide(txn, toDecide);
      });

  /// Whether an earlier listing had any that should still be in the gallery.
  Future<bool> hasImages() async =>
      (await _db.rawQuery('SELECT 1 FROM images WHERE $_notInBin LIMIT 1'))
          .isNotEmpty;

  /// Whether no other image has as many bytes, so that none can be an equal file.
  Future<bool> isOnlyOneOfItsSize(String id) async => (await _db.rawQuery(
    '''
        SELECT 1 FROM images i JOIN images same
          ON same.bytes = i.bytes AND same.id <> i.id
        WHERE i.id = ? LIMIT 1''',
    [id],
  )).isEmpty;

  /// Whether a search has opened an image already.
  Future<bool> hasOpened() async =>
      (await _db.rawQuery('SELECT 1 FROM prints LIMIT 1')).isNotEmpty;

  /// Forgets images that were not in this listing: they left the gallery.
  Future<void> removeUnlisted(int listing) => _db.transaction((txn) async {
    await _noteCrowdedMinutes(txn);
    await txn.delete(
      'images',
      // Those in the bin are not listed, but they may come back.
      where: 'listing <> ? AND id NOT IN (SELECT id FROM bin)',
      whereArgs: [listing],
    );
    await txn.rawDelete(
      'DELETE FROM prints WHERE id NOT IN (SELECT id FROM images)',
    );
  });

  /// What the last listing said about those of [ids] that are in the gallery, as
  /// far as we know.
  Future<List<ListedFile>> listed(List<String> ids) async => <ListedFile>[
    for (final table in ['videos', 'images'])
      for (final part in _parts(ids))
        for (final row in await _db.query(
          table,
          columns: ['id', 'name', 'bytes', 'changed_at', 'favourite'],
          where: 'id IN (${_marks(part)}) AND $_notInBin',
          whereArgs: part,
        ))
          (
            id: row['id']! as String,
            name: row['name']! as String,
            bytes: row['bytes']! as int,
            changedAt: DateTime.fromMillisecondsSinceEpoch(
              row['changed_at']! as int,
            ),
            isFavourite: row['favourite'] == 1,
          ),
  ];

  /// These have left the gallery in another app, or were edited there. The next
  /// search finds what is left of them, as after [removeUnlisted].
  Future<void> noteLeft(List<String> ids) => _db.transaction((txn) async {
    await _noteCrowdedMinutes(txn);
    for (final part in _parts(ids)) {
      for (final table in ['videos', 'images', 'prints']) {
        await txn.delete(
          table,
          where: 'id IN (${_marks(part)})',
          whereArgs: part,
        );
      }
    }
    await _dropBrokenGroups(txn);
  });

  /// The person has made these their favourites since the last search.
  Future<void> noteFavourites(List<String> ids) async {
    if (ids.isEmpty) return;
    await _db.transaction((txn) async {
      for (final part in _parts(ids)) {
        for (final table in ['videos', 'images']) {
          await txn.rawUpdate(
            'UPDATE $table SET favourite = 1 WHERE id IN (${_marks(part)})',
            part,
          );
        }
      }
      await _decide(txn, ids);
    });
  }

  // Copies.

  /// Every image that may be a copy, with its content key if it has one. Never
  /// a photo from the camera.
  Future<Map<MediaItem, String?>> comparable() async {
    final rows = await _db.query(
      'images',
      columns: [..._itemColumns, 'content_key'],
      where: '(guards IS NULL OR guards NOT LIKE ?) AND $_notInBin',
      whereArgs: ['%${Guard.takenWithCamera.name}%'],
    );
    return <MediaItem, String?>{
      for (final row in rows) _item(row): row['content_key'] as String?,
    };
  }

  Future<void> saveContentKeys(Map<String, String> keys) async {
    final batch = _db.batch();
    for (final MapEntry(key: id, value: key) in keys.entries) {
      batch.update(
        'images',
        {'content_key': key},
        where: 'id = ?',
        whereArgs: [id],
      );
    }
    await batch.commit(noResult: true);
  }

  /// The hash of every image that has one.
  Future<Map<String, int>> hashes() async => <String, int>{
    for (final row in await _db.query('prints', columns: ['id', 'hash']))
      row['id']! as String: row['hash']! as int,
  };

  Future<Map<String, ImageFingerprint>> fingerprints(List<String> ids) async =>
      <String, ImageFingerprint>{
        for (final part in _parts(ids))
          for (final row in await _db.query(
            'prints',
            columns: _printColumns,
            where: 'id IN (${_marks(part)})',
            whereArgs: part,
          ))
            row['id']! as String: _print(row),
      };

  /// In parts, because an Android cursor holds only two megabytes.
  static Future<List<MapEntry<String, ImageFingerprint>>> _readPrints(
    DatabaseExecutor db,
    String table,
  ) async {
    final result = <MapEntry<String, ImageFingerprint>>[];
    var after = 0;
    while (true) {
      final rows = await db.query(
        table,
        columns: ['rowid AS place', ..._printColumns],
        where: 'rowid > ?',
        whereArgs: [after],
        orderBy: 'rowid',
        limit: 500,
      );
      if (rows.isEmpty) return result;
      for (final row in rows) {
        result.add(MapEntry(row['id']! as String, _print(row)));
      }
      after = rows.last['place']! as int;
    }
  }

  /// Puts every image in its group, and those not in [places] in none. Unless
  /// these are only the first ones: then the others stay as they are.
  Future<void> saveCopies(
    Map<String, CopyPlace> places, {
    bool areAll = true,
    required bool Function() isStopped,
  }) async {
    final rows = await _db.query(
      'images',
      columns: ['id', 'copy_group', 'best_copy', 'same_bytes'],
      where: 'copy_group IS NOT NULL',
    );
    final before = <String, CopyPlace>{
      for (final row in rows) row['id']! as String: _place(row)!,
    };
    // Before any group is saved, so that no copy is ticked for a moment.
    final told = await _tellNewCopies(places);
    final toDecide = <String>[
      for (final id in before.keys)
        if (areAll && !places.containsKey(id)) id,
      for (final MapEntry(key: id, value: place) in places.entries)
        // A near copy also depends on the words of the best one, which may
        // have been read since.
        if (before[id] != place ||
            !(place.isBest || place.sameBytes) ||
            told.contains(id))
          id,
    ];
    // The copy that stays is saved before the others of its group, and an
    // earlier one after them. So its copies are never ticked alone.
    int turn(String id) => places[id]?.isBest ?? false
        ? 0
        : before[id]?.isBest ?? false
        ? 2
        : 1;
    final inOrder = <String>[
      for (var now = 0; now < 3; now++)
        for (final id in toDecide)
          if (turn(id) == now) id,
    ];
    for (final ids in _parts(inOrder)) {
      if (isStopped()) break;
      await _db.transaction((txn) async {
        // The person may have moved the copy that stays since we compared.
        final groups = <String>{for (final id in ids) ?places[id]?.group};
        final staying = <String>{
          for (final row in await txn.query(
            'images',
            columns: ['id'],
            where: 'id IN (${_marks(groups.toList())}) AND $_notInBin',
            whereArgs: groups.toList(),
          ))
            row['id']! as String,
        };
        final batch = txn.batch();
        for (final id in ids) {
          final own = places[id];
          final place = staying.contains(own?.group) ? own : null;
          batch.update(
            'images',
            {
              'copy_group': place?.group,
              'best_copy': (place?.isBest ?? false) ? 1 : 0,
              'same_bytes': (place?.sameBytes ?? false) ? 1 : 0,
            },
            where: 'id = ?',
            whereArgs: [id],
          );
        }
        await batch.commit(noResult: true);
        await _decide(txn, ids);
      });
    }
    await _db.transaction(_dropBrokenGroups);
  }

  /// Like [_tellCopies], for groups that were only just found.
  Future<Set<String>> _tellNewCopies(Map<String, CopyPlace> places) =>
      _db.transaction((txn) async {
        final groups = <String>{
          for (final row in await txn.query(
            'images',
            columns: ['id'],
            where: _showsPeople,
          ))
            ?places[row['id']]?.group,
        };
        final ids = <String>[
          for (final MapEntry(key: id, value: place) in places.entries)
            if (groups.contains(place.group)) id,
        ];
        for (final part in _parts(ids)) {
          await _markPeople(
            txn,
            await txn.query(
              'images',
              columns: ['id', 'safety'],
              where: 'id IN (${_marks(part)})',
              whereArgs: part,
            ),
          );
        }
        await _decide(txn, ids);
        return ids.toSet();
      });

  // Reading.

  /// Images still to be opened, the likeliest forwards first, and behind them
  /// the [ToOpen.doubtful] ones.
  Future<ToOpen> unread() async {
    if (_owedTries.isNotEmpty) await giveBackTries();
    _trying.clear();
    final rows = await _db.query(
      'images',
      columns: ['id', 'name', 'source', 'added_at', 'tries'],
      where: 'finished = 0 AND tries < ? AND $_notInBin',
      whereArgs: [_maxTries],
    );
    if (rows.isEmpty) return ToOpen.nothing;
    // All images count here, also those that were opened before.
    final crowded = await _db.rawQuery(
      '''
      SELECT added_at / ${Duration.millisecondsPerMinute} AS minute FROM images
      GROUP BY minute HAVING count(*) >= ?''',
      [ReadingOrder.crowd],
    );
    final order = ReadingOrder(
      _rules.book.festivals,
      crowdedMinutes: <int>{for (final row in crowded) row['minute']! as int},
    );
    final sorted = order.sort(<ListedImage>[
      for (final row in rows)
        (
          id: row['id']! as String,
          name: row['name']! as String,
          source: MediaSource.values.byName(row['source']! as String),
          addedAt: DateTime.fromMillisecondsSinceEpoch(row['added_at']! as int),
        ),
    ]);
    return ToOpen._(sorted, <String, int>{
      for (final row in rows) row['id']! as String: row['tries']! as int,
    });
  }

  /// Call before opening these images, and announce a [ToOpen.doubtful] one
  /// alone. If one of them brings the app down, the scan gets past it after a
  /// few tries.
  Future<void> startReading(List<String> ids) async {
    await _db.rawUpdate(
      'UPDATE images SET tries = tries + 1 WHERE id IN (${_marks(ids)})',
      ids,
    );
    _trying.addAll(ids);
  }

  /// Announced with [startReading], and not saved yet.
  final Set<String> _trying = <String>{};
  final Set<String> _owedTries = <String>{};

  /// Call when a scan ended for a reason that has nothing to do with the images
  /// that were open. If this fails too, [unread] tries again.
  Future<void> giveBackTries() async {
    _owedTries.addAll(_trying);
    _trying.clear();
    await _db.transaction((txn) async {
      for (final ids in _parts(_owedTries.toList())) {
        await txn.rawUpdate(
          'UPDATE images SET tries = max(0, tries - 1) '
          'WHERE id IN (${_marks(ids)})',
          ids,
        );
      }
    });
    _owedTries.clear();
  }

  /// [notTried] were announced with [startReading] but never opened. Returns the
  /// images that need not be opened any more, because an equal file was.
  Future<Set<String>> saveReadings(
    List<ImageReading> readings, {
    List<String> notTried = const <String>[],
  }) async {
    final equal = await _saveReadings(readings, notTried);
    _trying
      ..removeAll(notTried)
      ..removeAll(readings.map((r) => r.id));
    return equal;
  }

  Future<Set<String>> _saveReadings(
    List<ImageReading> readings,
    List<String> notTried,
  ) => _db.transaction((txn) async {
    final items = await _items(txn, [for (final r in readings) r.id]);
    final batch = txn.batch();
    for (final reading in readings) {
      final item = items[reading.id];
      // Forgotten since the scan opened it.
      if (item == null) continue;
      batch.update(
        'images',
        {
          'finished': 1,
          'tries': 0,
          'favourite': reading.isFavourite ? 1 : 0,
          ..._notes(item, reading.text, reading.safety, reading.readings),
          'bytes': ?reading.bytes,
          'content_key': ?reading.contentKey,
        },
        where: 'id = ?',
        whereArgs: [reading.id],
      );
      final print = reading.fingerprint;
      if (print != null) {
        batch.insert('prints', {
          'id': reading.id,
          'hash': print.hash,
          'colours': Uint8List.fromList(zlib.encode(print.colours)),
          'aspect_ratio': print.aspectRatio,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }
    }
    if (notTried.isNotEmpty) {
      batch.rawUpdate(
        'UPDATE images SET tries = tries - 1 WHERE id IN (${_marks(notTried)})',
        notTried,
      );
    }
    await batch.commit(noResult: true);
    final opened = <String>[for (final r in readings) r.id];
    final equal = await _shareWithEqualFiles(txn, opened);
    final ids = <String>[...opened, ...equal];
    await _decide(
      txn,
      {
        ...ids,
        ...await _tellCopies(txn, ids),
        ...await _learnFromKept(txn, ids),
      }.toList(),
    );
    return equal;
  });

  // The second look for people.

  /// Whether this image, or an equal file, is about to be ticked. Then it needs
  /// a second look first.
  Future<bool> needsSecondLook(ImageReading reading) async {
    final row = (await _rowsToDecide(_db, [reading.id])).firstOrNull;
    if (row == null || reading.text == null) return false;
    final facts = _facts({
      ...row,
      'words': reading.text,
      'safety': _safetyToJson(reading.safety),
      if (reading.isFavourite) 'favourite': 1,
      // Its equal files are not opened, so this look is theirs too.
      if (row['same_bytes'] == 1) 'best_copy': 0,
    }, looksKept: false);
    final needed = _rules.lookNeeded(facts);
    final finding = _rules.decide(facts);
    return needed == LookNeeded.own ||
        _posters.needsLook(facts, finding) ||
        _news.needsLook(facts, finding);
  }

  /// Whether these first words, or the look of it, already make this image a
  /// paper. Reading can stop here: more words take that back only when they show
  /// that a screenshot is about the weather or cricket, and then it stays on
  /// Kept safe, which does no harm. A poster is full of what papers say, so its
  /// other words are needed.
  Future<bool> isPaper(String id, String words, SafetyFacts safety) async {
    final item = (await _items(_db, [id]))[id];
    if (item == null) return false;
    final facts = ImageFacts(item: item, text: words, safety: safety);
    final finding = _rules.decide(facts);
    return (finding?.guards.any(DecisionRules.papers.contains) ?? false) &&
        !_posters.mayBecomePoster(facts, finding) &&
        !_news.mayBecomeNews(facts, finding);
  }

  /// Whether this image came through a chat, such as WhatsApp.
  Future<bool> isFromChat(String id) async {
    final item = (await _items(_db, [id]))[id];
    return item != null && DecisionRules.isFromChat(item.source);
  }

  /// Whether this image was read as a greeting and will be ticked for it.
  Future<bool> isTickedGreeting(ImageReading reading) async {
    final row = (await _rowsToDecide(_db, [reading.id])).firstOrNull;
    if (row == null || reading.text == null) return false;
    return _rules.isTickedGreeting(
      _facts({
        ...row,
        'words': reading.text,
        'safety': _safetyToJson(reading.safety),
        if (reading.isFavourite) 'favourite': 1,
      }, looksKept: false),
    );
  }

  /// C43: [reading] with the words of a second reading, when one of [again]
  /// gives the image a tick that nothing in any reading holds
  /// (`second_reading.dart`). Null when the first reading stands, also when no
  /// second reading is wanted, and then [again] is not asked.
  Future<ImageReading?> afterSecondReading(
    ImageReading reading,
    List<Future<AgainWords?> Function()> again,
  ) async {
    final text = reading.text;
    if (text == null) return null;
    final row = (await _rowsToDecide(_db, [reading.id])).firstOrNull;
    if (row == null) return null;
    final first = _facts({
      ...row,
      'words': text,
      'safety': _safetyToJson(reading.safety),
      if (reading.isFavourite) 'favourite': 1,
    }, looksKept: false);
    final second = SecondReading(_rules);
    if (!second.isWanted(first)) return null;
    final read = <AgainWords>[for (final next in again) ?await next()];
    final chosen = second.choose(first, <ImageFacts>[
      for (final words in read) SecondReading.withWords(first, words),
    ]);
    if (chosen == null) return null;
    final words = read.firstWhere((words) => words.text == chosen.text);
    return ImageReading(
      id: reading.id,
      text: words.text,
      safety: SecondReading.withUnread(reading.safety, words),
      readings: <AgainWords>[
        (
          text: text,
          seesUnread: reading.safety.seesUnreadWriting,
          hasUnread: reading.safety.hasUnreadWords,
        ),
        ...read,
      ],
      isFavourite: reading.isFavourite,
      fingerprint: reading.fingerprint,
      bytes: reading.bytes,
      contentKey: reading.contentKey,
    );
  }

  static const String _waiting =
      'second_look = $_isWaiting AND tries < $_maxTries AND $_notInBin';

  /// Images that only the second look keeps from being ticked, the newest first,
  /// and behind them the [ToOpen.doubtful] ones. Announce them with
  /// [startReading].
  Future<ToOpen> waiting() async {
    if (_owedTries.isNotEmpty) await giveBackTries();
    final rows = await _db.query(
      'images',
      columns: ['id', 'tries'],
      where: _waiting,
      orderBy: 'added_at DESC, id DESC',
    );
    final tries = <String, int>{
      for (final row in rows) row['id']! as String: row['tries']! as int,
    };
    return ToOpen._(tries.keys, tries);
  }

  /// What the rules give words that may be a message for this person.
  static const int _perhapsPersonal = 40;

  /// The greetings, wishes and sayings on Take a look with nobody on them so
  /// far, whose words are surely for everybody. The app may offer to tick all of
  /// these at once, but only after a careful look for people (B75). The search
  /// asks for none, because no look gives them a tick in advance.
  static final String _wantsCarefulLook =
      """
      NOT ${_isIn('brought_back', 'i')} AND
      i.shelf = '${Shelf.notSure.name}' AND i.confidence > $_perhapsPersonal
      AND i.guards = '' AND i.safety IS NOT NULL AND i.second_look <> $_toJudge
      AND (${<Reason>[Reason.greetingText, Reason.festivalText, Reason.birthdayText, Reason.quoteText].map((r) => "i.reasons LIKE '%${r.name}%'").join(' OR ')})
      AND i.reasons NOT LIKE '%${Reason.devotionalText.name}%'
      AND i.safety NOT LIKE '%"person":true%'
      AND i.safety NOT LIKE '%"faces":[[%'
      AND i.id NOT IN (SELECT id FROM bin WHERE moved = 1)""";

  /// How far the careful look on Take a look is: who has passed it, how many
  /// wait, and which images to open for them, the newest first. A smaller copy
  /// can hide people that are plain to see on the copy that stays, so it waits
  /// for a look at that one too. Those in [without] could not be looked at. One
  /// that the person took out of the bin never passes: only they tick it again.
  Future<({Set<String> passed, int waiting, ToOpen toLook})> carefulLook({
    Set<String> without = const <String>{},
  }) async {
    if (_owedTries.isNotEmpty) await giveBackTries();
    final rows = await _db.rawQuery("""
      SELECT i.id, i.tries, i.safety LIKE '%"twice":true%' AS twice,
        i.copy_group IS NOT NULL AND i.best_copy = 0 AND i.same_bytes = 0
          AS by_best,
        best.id AS best, best.tries AS best_tries,
        best.safety LIKE '%"twice":true%' AS best_twice
      FROM images i LEFT JOIN images best ON best.id = i.copy_group
      WHERE $_wantsCarefulLook
      ORDER BY i.arrived_at DESC, i.id DESC""");
    final passed = <String>{};
    final tries = <String, int>{};
    var waiting = 0;
    bool canLook(String id, int before) =>
        before < _maxTries && !without.contains(id);
    for (final row in rows) {
      final id = row['id']! as String;
      final best = row['best'] as String?;
      final isLooked = row['twice'] == 1;
      final isBestLooked = row['by_best'] != 1 || row['best_twice'] == 1;
      if (isLooked && isBestLooked) {
        passed.add(id);
        continue;
      }
      final ownTries = row['tries']! as int;
      final bestTries = row['best_tries'] as int? ?? _maxTries;
      if (!isLooked && !canLook(id, ownTries) ||
          // Null when nobody has opened it, as with a photo from the camera.
          !isBestLooked &&
              (best == null ||
                  row['best_twice'] == null ||
                  !canLook(best, bestTries))) {
        continue;
      }
      waiting++;
      if (!isLooked) tries[id] = ownTries;
      if (!isBestLooked) tries[best!] = bestTries;
    }
    return (
      passed: passed,
      waiting: waiting,
      toLook: ToOpen._(tries.keys, tries),
    );
  }

  /// Saves what the second look found, also for equal files. [notTried] were
  /// announced but not looked at. Returns everything that is settled now. Only
  /// images that wait for it, unless [alsoUnasked].
  Future<Set<String>> saveLooks(
    Map<String, CloserLook> looks, {
    List<String> notTried = const <String>[],
    bool alsoUnasked = false,
  }) async {
    final isMeant = alsoUnasked
        ? """safety NOT LIKE '%"twice":true%'"""
        : 'second_look = $_isWaiting';
    final settled = await _db.transaction((txn) async {
      final ids = <String>{};
      final batch = txn.batch();
      for (final MapEntry(key: id, value: look) in looks.entries) {
        final rows = await txn.rawQuery(
          '''
          SELECT id, safety FROM images
          WHERE $isMeant AND safety IS NOT NULL AND (id = ?1 OR
            content_key = (SELECT content_key FROM images WHERE id = ?1))''',
          [id],
        );
        for (final row in rows) {
          final safety = _safetyFromJson(
            row['safety']! as String,
            const <Guard>[],
          );
          batch.update(
            'images',
            {'safety': _safetyToJson(safety.after(look)), 'tries': 0},
            where: 'id = ?',
            whereArgs: [row['id']],
          );
          ids.add(row['id']! as String);
        }
      }
      if (notTried.isNotEmpty) {
        batch.rawUpdate(
          'UPDATE images SET tries = tries - 1 '
          'WHERE id IN (${_marks(notTried)})',
          notTried,
        );
      }
      await batch.commit(noResult: true);
      await _decide(
        txn,
        {...ids, ...await _tellCopies(txn, ids.toList())}.toList(),
      );
      return ids;
    });
    _trying
      ..removeAll(notTried)
      ..removeAll(looks.keys);
    return settled;
  }

  /// Finishes the images whose bytes equal a file that an earlier scan opened.
  Future<void> finishEqualFiles() => _db.transaction((txn) async {
    final known = await txn.rawQuery(
      '''
      SELECT DISTINCT seen.id FROM images seen
      JOIN images i ON i.content_key = seen.content_key
      WHERE seen.finished = 1 AND seen.safety IS NOT NULL AND i.finished = 0''',
    );
    for (final part in _parts([
      for (final row in known) row['id']! as String,
    ])) {
      final ids = (await _shareWithEqualFiles(txn, part)).toList();
      await _decide(txn, {...ids, ...await _learnFromKept(txn, ids)}.toList());
    }
  });

  /// Equal bytes hold the same words and the same picture, so what [opened]
  /// told us is true for every equal file. Returns the ones that were unread.
  Future<Set<String>> _shareWithEqualFiles(
    Transaction txn,
    List<String> opened,
  ) async {
    final rows = await txn.rawQuery('''
      SELECT ${_itemColumns.map((c) => 'i.$c').join(', ')},
        seen.id AS seen, seen.words, seen.safety, seen.readings
      FROM images seen
      JOIN images i ON i.content_key = seen.content_key
      WHERE seen.id IN (${_marks(opened)}) AND i.finished = 0''', opened);
    final batch = txn.batch();
    for (final row in rows) {
      final item = _item(row);
      final safety = row['safety'] as String?;
      final wish = _wishesOnPapers[row['seen']];
      if (wish != null) _wishesOnPapers[item.id] = wish;
      batch
        ..update(
          'images',
          {
            'finished': 1,
            'tries': 0,
            // Decided anew, because a page in a screenshot is no paper, but
            // the same page from a chat is.
            if (safety != null)
              ..._notes(
                item,
                row['words'] as String?,
                _safetyFromJson(safety, const <Guard>[]),
                _readingsFromJson(row['readings'] as String?),
              ),
          },
          where: 'id = ?',
          whereArgs: [item.id],
        )
        ..rawInsert(
          '''
          INSERT OR REPLACE INTO prints (id, hash, colours, aspect_ratio)
          SELECT ?2, hash, colours, aspect_ratio FROM prints WHERE id = ?1''',
          [row['seen'], item.id],
        );
    }
    await batch.commit(noResult: true);
    return <String>{for (final row in rows) row['id']! as String};
  }

  /// Makes the next scan look at every image again. What is known about the
  /// person's own photos stays, because no scan opens them.
  Future<void> forgetResults() => _db.transaction((txn) async {
    _wishesOnPapers.clear();
    await txn.delete('images');
    await txn.delete('prints');
    await txn.delete('finished_search');
  });

  /// A search has reached its end.
  Future<void> noteFinished() =>
      _db.rawInsert('INSERT OR IGNORE INTO finished_search (one) VALUES (1)');

  // The person's own choice.

  Future<void> keep(List<String> ids) async {
    for (final part in _parts(ids)) {
      await _db.transaction((txn) async {
        final batch = txn.batch();
        for (final id in part) {
          // The name and size recognise it if the phone numbers its images
          // anew, for example after a reset of its library.
          batch.rawInsert(
            '''
            INSERT OR REPLACE INTO kept (id, name, bytes) VALUES (?1,
              coalesce((SELECT name FROM images WHERE id = ?1),
                (SELECT name FROM videos WHERE id = ?1)),
              coalesce((SELECT bytes FROM images WHERE id = ?1),
                (SELECT bytes FROM videos WHERE id = ?1)))''',
            [id],
          );
        }
        await batch.commit(noResult: true);
        await _decide(
          txn,
          {...part, ...await _learnFromKept(txn, part)}.toList(),
        );
      });
    }
  }

  /// Remembers what the kept ones among [ids] look like, and returns the images
  /// that may now have to be decided again. An image that was kept before it
  /// was opened is learned from once it has been.
  Future<Set<String>> _learnFromKept(Transaction txn, List<String> ids) async {
    final kept = <Map<String, Object?>>[
      for (final part in _parts(ids))
        ...await txn.rawQuery('''
          SELECT i.id, i.content_key, p.hash, p.colours, p.aspect_ratio
          FROM images i LEFT JOIN prints p ON p.id = i.id
          WHERE i.id IN (${_marks(part)}) AND ${_isKept('i')}''', part),
    ];
    if (kept.isEmpty) return const <String>{};
    final looks = <Map<String, Object?>>[
      for (final row in kept)
        if (row['hash'] != null) row,
    ];
    final batch = txn.batch();
    for (final row in looks) {
      batch.insert('kept_looks', {
        for (final column in _printColumns) column: row[column],
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
    }
    await batch.commit(noResult: true);
    _keptLooks = null;

    final keys = <String>{
      for (final row in kept) ?row['content_key'] as String?,
    };
    final hashes = <int>{for (final row in looks) row['hash']! as int};
    return <String>{
      for (final part in _parts(keys.toList()))
        for (final row in await txn.query(
          'images',
          columns: ['id'],
          where: 'content_key IN (${_marks(part)})',
          whereArgs: part,
        ))
          row['id']! as String,
      // Only a first look. [_decide] compares the colours as well.
      if (hashes.isNotEmpty)
        for (final row in await txn.query('prints', columns: ['id', 'hash']))
          if (hashes.any((h) => _isNear(h, row['hash']! as int)))
            row['id']! as String,
    };
  }

  static bool _isNear(int a, int b) =>
      ImageFingerprint.hashDistance(a, b) <= ImageFingerprint.maxHashDistance;

  /// Which of [ids] look like an image that the person kept.
  Future<Set<String>> _likeKept(Transaction txn, List<String> ids) async {
    final looks = _keptLooks ??= [
      for (final look in await _readPrints(txn, 'kept_looks')) look.value,
    ];
    if (looks.isEmpty) return const <String>{};
    final rows = await txn.query(
      'prints',
      columns: _printColumns,
      where: 'id IN (${_marks(ids)})',
      whereArgs: ids,
    );
    final result = <String>{};
    for (final row in rows) {
      final hash = row['hash']! as int;
      final near = looks.where((look) => _isNear(look.hash, hash));
      if (near.isEmpty) continue;
      if (near.any(_print(row).looksLike)) result.add(row['id']! as String);
    }
    return result;
  }

  // The bin.

  /// What the last listing said about these images and videos.
  Future<Map<String, SavedFile>> files(List<String> ids) async =>
      <String, SavedFile>{
        for (final table in ['videos', 'images'])
          for (final part in _parts(ids))
            for (final row in await _db.query(
              table,
              columns: ['id', 'name', 'bytes'],
              where: 'id IN (${_marks(part)})',
              whereArgs: part,
            ))
              row['id']! as String: _file(row),
      };

  /// `moved` is false as long as we do not know what became of the question.
  Future<List<({SavedFile file, DateTime at, bool moved})>> binNotes() async =>
      [
        for (final row in await _db.query('bin', orderBy: 'asked_at, id'))
          (
            file: _file(row),
            at: DateTime.fromMillisecondsSinceEpoch(row['asked_at']! as int),
            moved: row['moved'] == 1,
          ),
      ];

  /// The person is about to be asked about these.
  Future<void> noteAsked(List<SavedFile> files, DateTime at) async {
    final batch = _db.batch();
    for (final file in files) {
      batch.insert('bin', {
        'id': file.id,
        'name': file.name,
        'bytes': file.bytes,
        'asked_at': at.millisecondsSinceEpoch,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }
    await batch.commit(noResult: true);
  }

  /// These are in the bin now.
  Future<void> markMoved(List<String> ids) => _db.transaction((txn) async {
    for (final part in _parts(ids)) {
      await txn.rawUpdate(
        'UPDATE bin SET moved = 1 WHERE id IN (${_marks(part)})',
        part,
      );
    }
    await _noteCleared(txn, ids);
    await _dropBrokenGroups(txn);
  });

  /// These are in the gallery, as before. Those that had been in the bin were
  /// brought back by the person.
  Future<void> leaveBin(List<String> ids) => _db.transaction((txn) async {
    for (final part in _parts(ids)) {
      await txn.rawInsert('''
        INSERT OR REPLACE INTO brought_back (id, name, bytes)
        SELECT id, name, bytes FROM bin
        WHERE moved = 1 AND id IN (${_marks(part)})''', part);
      for (final table in ['bin', 'binned_forwards']) {
        await txn.delete(
          table,
          where: 'id IN (${_marks(part)})',
          whereArgs: part,
        );
      }
    }
    await _dropBrokenGroups(txn);
    await _decide(txn, ids);
  });

  static const List<String> _aboutOne = <String>[
    'bin',
    'brought_back',
    'images',
    'own_photos',
    'prints',
    'videos',
  ];

  /// These have left the phone.
  Future<void> forget(List<String> ids) => _db.transaction((txn) async {
    for (final part in _parts(ids)) {
      await txn.rawUpdate(
        'UPDATE binned_forwards SET id = NULL WHERE id IN (${_marks(part)})',
        part,
      );
      for (final table in _aboutOne) {
        await txn.delete(
          table,
          where: 'id IN (${_marks(part)})',
          whereArgs: part,
        );
      }
    }
  });

  // Own photos.

  /// The person's own photos from the camera that were taken within a few days
  /// of [day] in an earlier year. `addedAt` of each is the day it was taken.
  ///
  /// With [listKnowsDay], as on an iPhone, the list says when a photo was
  /// taken. It cannot tell every photo from the camera there, but the search
  /// has opened the others and seen the camera's details.
  Future<List<CameraPhoto>> ownPhotos(
    DateTime day, {
    required bool listKnowsDay,
  }) => _db.readTransaction((txn) async {
    // Two more days, because these are days in London.
    final near = <String>[
      for (var i = -daysAround - 1; i <= daysAround + 1; i++)
        _monthAndDay(DateTime.utc(day.year, day.month, day.day + i)),
      // In a leap year there is one more day between two dates in March.
      '0229',
    ];
    final isNear = '''
      strftime('%m%d', added_at / 1000, 'unixepoch') IN (${_marks(near)})''';
    final names = <String>[
      if (!listKnowsDay)
        for (final date in near) ...[
          '*20[0-9][0-9]$date*',
          '*20[0-9][0-9][-_]${date.substring(0, 2)}[-_]${date.substring(2)}*',
        ],
    ];
    final fromCamera = listKnowsDay
        ? """
          folder = '' AND (source = '${MediaSource.camera.name}' OR
            source = '${MediaSource.other.name}' AND
            guards LIKE '%${Guard.takenWithCamera.name}%')"""
        : "source = '${MediaSource.camera.name}'";
    final rows = await txn.rawQuery(
      '''
      SELECT ${_itemColumns.join(', ')}, name, added_at, changed_at
      FROM images
      WHERE $fromCamera AND $_notInBin AND ($isNear
        ${names.map((_) => 'OR name GLOB ?').join(' ')})''',
      [...near, ...names],
    );
    final crowded = <int>{
      if (!listKnowsDay)
        for (final row in await txn.rawQuery(
          '''
          SELECT minute FROM crowded_minutes UNION
          SELECT added_at / ${Duration.millisecondsPerMinute} AS minute
          FROM images WHERE $isNear GROUP BY minute HAVING count(*) >= ?''',
          [...near, ReadingOrder.crowd],
        ))
          row['minute']! as int,
    };
    final photos = <CameraPhoto>[];
    for (final row in rows) {
      final item = _item(row);
      final name = row['name']! as String;
      final addedAt = DateTime.fromMillisecondsSinceEpoch(
        row['added_at']! as int,
      );
      final taken = listKnowsDay
          ? addedAt
          : dayTaken(
              name: name,
              addedAt: addedAt,
              changedAt: DateTime.fromMillisecondsSinceEpoch(
                row['changed_at']! as int,
              ),
              isCrowded: crowded.contains(ReadingOrder.minuteOf(addedAt)),
            );
      if (taken == null || !isThisWeekInAnEarlierYear(taken, day)) continue;
      photos.add((
        name: name,
        item: MediaItem(
          id: item.id,
          // An iPhone's list does not say it for each of them.
          source: MediaSource.camera,
          bytes: item.bytes,
          width: item.width,
          height: item.height,
          addedAt: taken,
        ),
      ));
    }
    return photos;
  });

  static String _monthAndDay(DateTime day) =>
      '${day.month}'.padLeft(2, '0') + '${day.day}'.padLeft(2, '0');

  // A year in numbers.

  static Future<void> _noteCrowdedMinutes(Transaction txn) => txn.rawInsert(
    '''
    INSERT OR IGNORE INTO crowded_minutes (minute)
    SELECT added_at / ${Duration.millisecondsPerMinute} AS minute FROM images
    GROUP BY minute HAVING count(*) >= ?''',
    [ReadingOrder.crowd],
  );

  static final String _yearShelves = yearKinds
      .map((shelf) => "'${shelf.name}'")
      .join(', ');

  static const String _yearColumns =
      '''
      id, name, added_at, shelf, festival_key,
      added_at / ${Duration.millisecondsPerMinute} IN (
        SELECT minute FROM crowded_minutes) AS is_crowded''';

  ({Shelf shelf, Arrival arrival, String? festivalKey}) _forward(
    Map<String, Object?> row,
  ) {
    final arrival = arrivalOf(
      name: row['name']! as String,
      addedAt: DateTime.fromMillisecondsSinceEpoch(row['added_at']! as int),
      isCrowded: row['is_crowded'] == 1,
    );
    return (
      shelf: Shelf.values.byName(row['shelf']! as String),
      arrival: arrival,
      festivalKey: festivalOn(
        arrival,
        row['festival_key'] as String?,
        _rules.book.festivals,
      ),
    );
  }

  /// Writes down what [year] will want to know about these once they have left
  /// the phone.
  Future<void> _noteCleared(Transaction txn, List<String> ids) async {
    if (ids.isEmpty) return;
    await _noteCrowdedMinutes(txn);
    for (final part in _parts(ids)) {
      final rows = await txn.rawQuery('''
        SELECT $_yearColumns FROM images
        WHERE id IN (${_marks(part)}) AND shelf IN ($_yearShelves)
          AND NOT EXISTS (SELECT 1 FROM binned_forwards b WHERE b.id = images.id)
        ''', part);
      final batch = txn.batch();
      for (final row in rows) {
        final (:shelf, :arrival, :festivalKey) = _forward(row);
        final (:day, :isSure) = arrival;
        batch.insert('binned_forwards', {
          'id': row['id'],
          'shelf': shelf.name,
          'day': day.year * 10000 + day.month * 100 + day.day,
          'day_is_sure': isSure ? 1 : 0,
          'festival_key': festivalKey,
        });
      }
      await batch.commit(noResult: true);
    }
  }

  /// Null until a search has finished, and for a year without any.
  Future<YearInForwards?> year(int year) => _db.readTransaction((txn) async {
    if ((await txn.query('finished_search')).isEmpty) return null;
    final count = YearCount(year);
    final images = await txn.rawQuery(
      '''
      SELECT $_yearColumns FROM images
      WHERE shelf IN ($_yearShelves) AND added_at >= ? AND $_notInBin''',
      // A file name can say an earlier day than the time, never a later one but
      // for a time zone.
      [DateTime(year - 1, 12, 30).millisecondsSinceEpoch],
    );
    for (final row in images) {
      final (:shelf, :arrival, :festivalKey) = _forward(row);
      count.add(shelf, arrival, festivalKey);
    }
    final cleared = await txn.query(
      'binned_forwards',
      where: 'day / 10000 = ?',
      whereArgs: [year],
    );
    for (final row in cleared) {
      final day = row['day']! as int;
      count.add(Shelf.values.byName(row['shelf']! as String), (
        day: DateTime(day ~/ 10000, day ~/ 100 % 100, day % 100),
        isSure: row['day_is_sure'] == 1,
      ), row['festival_key'] as String?);
    }
    return count.result();
  });

  /// A copy may only be suggested while the best one stays in the gallery. The
  /// next scan finds the copies that are left again.
  Future<void> _dropBrokenGroups(Transaction txn) async {
    final rows = await txn.rawQuery('''
      SELECT id FROM images WHERE copy_group IS NOT NULL AND $_notInBin
        AND copy_group NOT IN (
          SELECT copy_group FROM images
          WHERE copy_group IS NOT NULL AND $_notInBin
          GROUP BY copy_group HAVING count(*) > 1 AND max(best_copy) = 1)''');
    final ids = <String>[for (final row in rows) row['id']! as String];
    for (final part in _parts(ids)) {
      await txn.rawUpdate(
        'UPDATE images SET copy_group = NULL, best_copy = 0, same_bytes = 0 '
        'WHERE id IN (${_marks(part)})',
        part,
      );
    }
    await _decide(txn, ids);
  }

  static SavedFile _file(Map<String, Object?> row) => (
    id: row['id']! as String,
    name: row['name']! as String,
    bytes: row['bytes']! as int,
  );

  // Answers.

  Future<ScanProgress> progress(ScanStage stage, {int? done}) async {
    final row = (await _db.rawQuery(
      '''
      SELECT count(*) AS total,
        coalesce(sum(
          (finished = 1 AND second_look IN (0, $_waitsForBest)) OR tries >= ?), 0) AS done,
        coalesce(sum(ticked), 0) AS ticked,
        coalesce(sum(ticked * bytes), 0) AS ticked_bytes
      FROM images WHERE $_notInBin''',
      [_maxTries],
    )).single;
    return ScanProgress(
      stage: stage,
      done: done ?? row['done']! as int,
      total: row['total']! as int,
      foundCount: row['ticked']! as int,
      foundBytes: row['ticked_bytes']! as int,
    );
  }

  /// How many of these are read, for the owner's own exam.
  Future<int> doneOf(List<String> ids) async {
    var done = 0;
    for (final part in _parts(ids)) {
      done += _int(
        await _db.rawQuery('''
          SELECT count(*) AS n FROM images WHERE id IN (${_marks(part)}) AND (
            (finished = 1 AND second_look IN (0, $_waitsForBest))
            OR tries >= $_maxTries)''', part),
        'n',
      );
    }
    return done;
  }

  /// How many listed images came from each place and how large they are
  /// together. `unsized` of them have no known size and count as nothing.
  Future<Map<MediaSource, ({PlaceSummary space, int unsized})>>
  spaceBySource() async => <MediaSource, ({PlaceSummary space, int unsized})>{
    for (final row in await _db.rawQuery('''
          SELECT source, count(*) AS n, sum(bytes) AS size,
            sum(bytes = 0) AS unsized
          FROM images WHERE $_notInBin GROUP BY source'''))
      MediaSource.values.byName(row['source']! as String): (
        space: PlaceSummary(
          count: row['n']! as int,
          bytes: row['size']! as int,
        ),
        unsized: row['unsized']! as int,
      ),
  };

  Future<List<ShelfSummary>> shelves() => _db.readTransaction((txn) async {
    final rows = await txn.rawQuery('''
      SELECT shelf, count(*) AS n, sum(bytes) AS size, sum(ticked) AS ticked,
        sum(ticked * bytes) AS ticked_bytes
      FROM images WHERE shelf IS NOT NULL AND $_notInBin
      GROUP BY shelf ORDER BY size DESC, shelf''');
    return <ShelfSummary>[
      for (final row in rows)
        ShelfSummary(
          shelf: Shelf.values.byName(row['shelf']! as String),
          count: row['n']! as int,
          bytes: row['size']! as int,
          tickedCount: row['ticked']! as int,
          tickedBytes: row['ticked_bytes']! as int,
          coverIds: <String>[
            for (final cover in await txn.query(
              'images',
              columns: ['id'],
              where: 'shelf = ? AND $_notInBin',
              whereArgs: [row['shelf']],
              orderBy: 'arrived_at DESC, id DESC',
              limit: 4,
            ))
              cover['id']! as String,
          ],
        ),
    ];
  });

  /// Papers that also carry a greeting or the like, seen since the app was
  /// opened. In memory only, and without a word of them.
  final Map<String, Explanation> _wishesOnPapers = <String, Explanation>{};

  /// Why images were not ticked, in numbers only.
  Future<String> explainTicks() async {
    final tally = TickTally();
    final ids = <String>[
      for (final row in await _db.query(
        'images',
        columns: ['id'],
        where: _notInBin,
      ))
        row['id']! as String,
    ];
    for (final part in _parts(ids)) {
      await _db.readTransaction((txn) async {
        final likeKept = await _likeKept(txn, part);
        for (final row in await _rowsToDecide(txn, part)) {
          if (row['safety'] == null) {
            tally.addUnseen();
            continue;
          }
          final id = row['id']! as String;
          final facts = _facts(
            row,
            looksKept: row['equals_kept'] == 1 || likeKept.contains(id),
          );
          tally.add(
            facts,
            _explain(_judge(facts, row)),
            paper: _wishesOnPapers[id],
          );
        }
      });
    }
    return tally.describe(await shelves());
  }

  /// What the rules make of these images, and in fixed words why one has no
  /// tick, for the owner's own exam in the lab app. Leaves out those that are not
  /// in the gallery any more.
  Future<Map<String, ({Finding? finding, Set<String> reasons})>> judged(
    List<String> ids,
  ) async {
    final result = <String, ({Finding? finding, Set<String> reasons})>{};
    for (final part in _parts(ids)) {
      await _db.readTransaction((txn) async {
        final likeKept = await _likeKept(txn, part);
        for (final row in await _rowsToDecide(txn, part)) {
          final id = row['id']! as String;
          final facts = _facts(
            row,
            looksKept: row['equals_kept'] == 1 || likeKept.contains(id),
          );
          final judged = _judge(facts, row);
          result[id] = (
            finding: judged.finding,
            reasons: judged.finding?.tickedInAdvance ?? false
                ? const <String>{}
                : _whyNoTick(judged),
          );
        }
      });
    }
    return result;
  }

  _Judged _judge(ImageFacts facts, Map<String, Object?> row) =>
      SecondReading(_rules)
          .judge(facts, _readingsFromJson(row['readings'] as String?));

  Explanation _explain(_Judged judged) {
    final seen = _rules.explain(judged.by);
    if (!seen.isTicked || (judged.finding?.tickedInAdvance ?? false)) {
      return seen;
    }
    // The rules would tick this reading, but it names faith.
    return Explanation(
      wordCount: seen.wordCount,
      kinds: seen.kinds,
      isTicked: false,
      reasons: const <WhyNot>{WhyNot.faith},
    );
  }

  /// Never empty. The rules explain only images on which they know some words.
  Set<String> _whyNoTick(_Judged judged) {
    final (:finding, by: facts) = judged;
    final safety = facts.safety;
    if (safety == null) return const <String>{'it could not be opened'};
    final explained = _explain(judged);
    final guards = finding?.guards ?? const <Guard>[];
    final reasons = <WhyNot>{
      ...explained.reasons,
      if (guards.any(DecisionRules.papers.contains)) WhyNot.paper,
      if (guards.contains(Guard.takenWithCamera)) WhyNot.camera,
      if (safety.hasPeople || guards.contains(Guard.faceInPhoto)) WhyNot.face,
      if (guards.contains(Guard.favourite) ||
          guards.contains(Guard.keptByUser) ||
          facts.looksKept ||
          facts.wasBroughtBack)
        WhyNot.chosen,
      if (safety.hasUnreadWords) WhyNot.unread,
      if (facts.repeat?.isBest ?? false) WhyNot.staying,
    };
    return <String>{
      for (final reason in reasons) reason.label,
      // Of a paper no words are kept, and of a safe photo none are read.
      if (explained.reasons.isEmpty && facts.text != null)
        explained.wordCount == 0
            ? 'no words were found on it'
            : 'no greeting, festival, birthday or quote was seen in its words',
      if (reasons.isEmpty && facts.text == null) 'its words were not read',
    };
  }

  Future<List<FestivalSummary>> festivals() async {
    final rows = await _db.rawQuery('''
      SELECT festival_key, count(*) AS n, sum(bytes) AS size FROM images
      WHERE shelf = '${Shelf.festivals.name}' AND festival_key IS NOT NULL
        AND $_notInBin
      GROUP BY festival_key ORDER BY size DESC, festival_key''');
    return <FestivalSummary>[
      for (final row in rows)
        FestivalSummary(
          key: row['festival_key']! as String,
          count: row['n']! as int,
          bytes: row['size']! as int,
        ),
    ];
  }

  Future<List<Finding>> findings(
    Shelf shelf, {
    required int offset,
    required int limit,
    String? festivalKey,
  }) async {
    final rows = await _db.query(
      'images',
      columns: [
        ..._itemColumns,
        'shelf',
        'confidence',
        'reasons',
        'guards',
        'copy_group',
        'best_copy',
        'festival_key',
      ],
      where: festivalKey == null
          ? 'shelf = ? AND $_notInBin'
          : 'shelf = ? AND festival_key = ? AND $_notInBin',
      whereArgs: [shelf.name, ?festivalKey],
      orderBy: 'arrived_at DESC, id DESC',
      offset: offset,
      limit: limit,
    );
    return <Finding>[
      for (final row in rows)
        Finding(
          item: _item(row),
          shelf: shelf,
          confidence: row['confidence']! as int,
          reasons: _named(Reason.values, row['reasons']),
          guards: _named(Guard.values, row['guards']),
          copyGroup: row['copy_group'] as String?,
          isBestCopy: row['best_copy'] == 1,
          festivalKey: row['festival_key'] as String?,
        ),
    ];
  }

  // Old screenshots.

  /// What [_onNoShelf] needs.
  static final List<String> _noShelfColumns = <String>[
    ..._itemColumns,
    '$_showsPeople AS shows_people',
    '${_isIn('brought_back', 'images')} AS was_brought_back',
  ];

  /// A screenshot, a poster, or news. It is never ticked in advance. The guards
  /// say what one tap on a whole year leaves out: one with a person on it, and
  /// one that the person took out of the bin. The person can still tick it.
  static Finding _onNoShelf(Map<String, Object?> row) => Finding(
    item: _item(row),
    shelf: Shelf.notSure,
    confidence: 0,
    guards: <Guard>[
      if (row['shows_people'] == 1) Guard.faceInPhoto,
      if (row['was_brought_back'] == 1) Guard.keptByUser,
    ],
  );

  static final String _isScreenshot =
      "source = '${MediaSource.screenshot.name}' AND $_notInBin";

  /// Those that were not opened yet, or that are on a shelf of their own, count
  /// nowhere.
  Future<ScreenshotSummary> screenshotSummary() async {
    final row = (await _db.rawQuery('''
      SELECT coalesce(sum(offered), 0) AS n,
        coalesce(sum(offered * bytes), 0) AS size,
        coalesce(sum(offered = 0 AND finished = 1 AND
          (shelf IS NULL OR shelf = '${Shelf.protected.name}')), 0) AS safe
      FROM images WHERE $_isScreenshot''')).single;
    return ScreenshotSummary(
      count: row['n']! as int,
      bytes: row['size']! as int,
      keptSafeCount: row['safe']! as int,
    );
  }

  /// Oldest first.
  Future<List<Finding>> screenshots({
    required int offset,
    required int limit,
  }) async => <Finding>[
    for (final row in await _db.query(
      'images',
      columns: _noShelfColumns,
      where: 'offered = 1 AND $_isScreenshot',
      orderBy: 'arrived_at, id',
      offset: offset,
      limit: limit,
    ))
      _onNoShelf(row),
  ];

  // Posters.

  String get _isPoster =>
      'poster_from <= ${_now().millisecondsSinceEpoch} AND shelf IS NULL '
      'AND $_notInBin';

  Future<PosterSummary> posterSummary() async {
    final row = (await _db.rawQuery('''
      SELECT count(*) AS n, coalesce(sum(bytes), 0) AS size
      FROM images WHERE $_isPoster''')).single;
    return PosterSummary(count: row['n']! as int, bytes: row['size']! as int);
  }

  /// Oldest first.
  Future<List<Finding>> posters({
    required int offset,
    required int limit,
  }) async => <Finding>[
    for (final row in await _db.query(
      'images',
      columns: _noShelfColumns,
      where: _isPoster,
      orderBy: 'arrived_at, id',
      offset: offset,
      limit: limit,
    ))
      _onNoShelf(row),
  ];

  /// Why this one is no poster, for the lab app. Null for an image that nobody
  /// has listed.
  Future<String?> explainPoster(String id) async {
    final row = (await _rowsToDecide(_db, [id])).firstOrNull;
    if (row == null) return null;
    final facts = _facts(row, looksKept: false);
    return _posters.explain(facts, _rules.decide(facts));
  }

  // News, tips and messages (C51).

  String get _isNews =>
      'news_from <= ${_now().millisecondsSinceEpoch} AND shelf IS NULL '
      'AND $_notInBin';

  Future<NewsSummary> newsSummary() async {
    final row = (await _db.rawQuery('''
      SELECT count(*) AS n, coalesce(sum(bytes), 0) AS size
      FROM images WHERE $_isNews''')).single;
    return NewsSummary(count: row['n']! as int, bytes: row['size']! as int);
  }

  /// Oldest first.
  Future<List<Finding>> news({required int offset, required int limit}) async =>
      <Finding>[
        for (final row in await _db.query(
          'images',
          columns: _noShelfColumns,
          where: _isNews,
          orderBy: 'arrived_at, id',
          offset: offset,
          limit: limit,
        ))
          _onNoShelf(row),
      ];

  /// Why this one is no news, tip or message, for the lab app. Null for an
  /// image that nobody has listed.
  Future<String?> explainNews(String id) async {
    final row = (await _rowsToDecide(_db, [id])).firstOrNull;
    if (row == null) return null;
    final facts = _facts(row, looksKept: false);
    return _news.explain(facts, _rules.decide(facts));
  }

  /// Lets the posters, news, tips and messages whose day has passed leave the
  /// shelf where they waited. Only a few on any day, so nobody waits for it.
  /// Those whose day is still to come go back there: the phone had a wrong date
  /// for a while.
  Future<void> letPostersGo() async {
    final now = _now().millisecondsSinceEpoch;
    final due = await _db.query(
      'images',
      columns: ['id'],
      where:
          '(poster_from <= ? OR news_from <= ?) AND shelf IS NOT NULL OR '
          '(poster_from > ? OR news_from > ?) AND shelf IS NULL',
      whereArgs: [now, now, now, now],
    );
    for (final part in _parts([for (final row in due) row['id']! as String])) {
      await _db.transaction((txn) => _decide(txn, part));
    }
  }

  // Deciding.

  /// An image that got a second reading was ticked for a greeting or the like,
  /// so it is no poster. Its other readings may show a paper, and no word of
  /// that may stay saved.
  static bool _mayBePoster(List<AgainWords> readings) => readings.isEmpty;

  /// What may be written down about an image that was read. We need to know
  /// that it is a bill, not what is written on it. So this is decided before
  /// anything is saved: what the database never held, no file of it can show.
  Map<String, Object?> _notes(
    MediaItem item,
    String? text,
    SafetyFacts safety,
    List<AgainWords> readings,
  ) {
    final judged = text == null
        ? null
        : SecondReading(
            _rules,
          ).judge(ImageFacts(item: item, text: text, safety: safety), readings);
    final finding = judged?.finding;
    final guards = finding?.guards ?? const <Guard>[];
    // A poster speaks to everybody, so its words may be saved. So do news, tips
    // and messages.
    final isPaper =
        judged != null &&
        SecondReading.isPaper(finding) &&
        !(_mayBePoster(readings) &&
            (_posters.needsLook(judged.by, finding) ||
                _posters.standsFrom(judged.by, finding) != null ||
                _news.needsLook(judged.by, finding) ||
                _news.standsFrom(judged.by, finding) != null));
    if (isPaper) {
      final seen = _rules.explain(judged.by);
      if (seen.kinds.isNotEmpty) _wishesOnPapers[item.id] = seen;
    }
    return <String, Object?>{
      'words': isPaper ? null : text,
      'readings': isPaper || readings.isEmpty
          ? null
          : _readingsToJson(readings),
      'safety': _safetyToJson(isPaper ? SafetyFacts(guards: guards) : safety),
    };
  }

  static Future<Map<String, MediaItem>> _items(
    DatabaseExecutor txn,
    List<String> ids,
  ) async => <String, MediaItem>{
    for (final row in await txn.query(
      'images',
      columns: _itemColumns,
      where: 'id IN (${_marks(ids)})',
      whereArgs: ids,
    ))
      row['id']! as String: _item(row),
  };

  static Future<List<Map<String, Object?>>> _rowsToDecide(
    DatabaseExecutor db,
    List<String> ids,
  ) => db.rawQuery('''
        SELECT ${_itemColumns.map((c) => 'i.$c').join(', ')},
          i.favourite, i.own_album, i.words, i.readings, i.safety, i.copy_group,
          i.best_copy, i.same_bytes, best.words AS best_words, best.safety AS best_safety,
          i.best_copy = 1 AND EXISTS (SELECT 1 FROM images c
            WHERE c.copy_group = i.copy_group
              AND c.second_look = $_waitsForBest) AS is_wanted,
          ${_isKept('i')} AS is_kept,
          ${_isIn('brought_back', 'i')} AS was_brought_back,
          EXISTS (SELECT 1 FROM images k WHERE k.content_key = i.content_key
            AND k.id <> i.id AND ${_isKept('k')}) AS equals_kept
        FROM images i LEFT JOIN images best ON best.id = i.copy_group
        WHERE i.id IN (${_marks(ids)})''', ids);

  /// Lets the rules decide again from what is saved, and saves their answer.
  Future<void> _decide(Transaction txn, List<String> ids) async {
    for (final part in _parts(ids)) {
      final rows = await _rowsToDecide(txn, part);
      final likeKept = await _likeKept(txn, part);
      final batch = txn.batch();
      for (final row in rows) {
        batch.update(
          'images',
          _decideOne(
            row,
            looksKept: row['equals_kept'] == 1 || likeKept.contains(row['id']),
          ),
          where: 'id = ?',
          whereArgs: [row['id']],
        );
      }
      await batch.commit(noResult: true);
      await txn.rawUpdate(
        '''
        UPDATE images SET second_look = $_isWaiting
        WHERE second_look = 0 AND safety NOT LIKE '%"twice":true%' AND id IN (
          SELECT copy_group FROM images
          WHERE id IN (${_marks(part)}) AND second_look = $_waitsForBest)''',
        part,
      );
    }
  }

  static bool _wasLookedAt(String? safety) =>
      safety != null && _safetyFromJson(safety, const <Guard>[]).lookedTwice;

  /// When one copy of a picture shows people, they are on every copy, even where
  /// they are too small to be seen. This is written down for each copy, so that
  /// it still holds when the one that shows them has left the gallery. Returns
  /// the copies that did not know it, and those that depend on [ids].
  Future<Set<String>> _tellCopies(Transaction txn, List<String> ids) async {
    final changed = <String>{};
    for (final part in _parts(ids)) {
      final rows = await txn.rawQuery('''
        SELECT copy_group, count(*) AS n, sum($_showsPeople) AS seen FROM images
        WHERE copy_group IN (
          SELECT copy_group FROM images WHERE id IN (${_marks(part)}))
        GROUP BY copy_group''', part);
      for (final row in rows) {
        final members = await txn.query(
          'images',
          columns: ['id', 'safety'],
          where: 'copy_group = ?',
          whereArgs: [row['copy_group']],
        );
        if ((row['seen'] as int? ?? 0) > 0) await _markPeople(txn, members);
        changed.addAll(members.map((m) => m['id']! as String));
      }
    }
    return changed;
  }

  static Future<void> _markPeople(
    Transaction txn,
    List<Map<String, Object?>> rows,
  ) async {
    final batch = txn.batch();
    for (final row in rows) {
      final saved = row['safety'] as String?;
      if (saved == null) continue;
      final safety = _safetyFromJson(saved, const <Guard>[]);
      if (safety.hasPeople) continue;
      batch.update(
        'images',
        {'safety': _safetyToJson(safety.withPerson())},
        where: 'id = ?',
        whereArgs: [row['id']],
      );
    }
    await batch.commit(noResult: true);
  }

  ImageFacts _facts(Map<String, Object?> row, {required bool looksKept}) {
    final own = <Guard>[
      if (row['favourite'] == 1) Guard.favourite,
      if (row['is_kept'] == 1 || row['own_album'] == 1) Guard.keptByUser,
    ];
    final saved = row['safety'] as String?;
    final place = _place(row);
    return ImageFacts(
      item: _item(row),
      text: row['words'] as String?,
      safety: saved != null
          ? _safetyFromJson(saved, own)
          : own.isEmpty
          ? null
          : SafetyFacts(guards: own),
      repeat: place == null
          ? null
          : RepeatFacts(
              group: place.group,
              isBest: place.isBest,
              sameBytes: place.sameBytes,
              bestText: row['best_words'] as String?,
              bestWasLookedAt: _wasLookedAt(row['best_safety'] as String?),
            ),
      looksKept: looksKept,
      wasBroughtBack: row['was_brought_back'] == 1,
    );
  }

  Map<String, Object?> _decideOne(
    Map<String, Object?> row, {
    required bool looksKept,
  }) {
    final facts = _facts(row, looksKept: looksKept);
    final (finding: decided, :by) = _judge(facts, row);
    final mayBePoster = _mayBePoster(
      _readingsFromJson(row['readings'] as String?),
    );
    final posterFrom = mayBePoster ? _posters.standsFrom(facts, decided) : null;
    // An image stands in one place only. `NewsRules` leaves posters out too.
    final newsFrom = mayBePoster && posterFrom == null
        ? _news.standsFrom(facts, decided)
        : null;
    // Until its day has passed it stays where the rules put it.
    final isPoster = posterFrom != null && !posterFrom.isAfter(_now());
    final isNews = newsFrom != null && !newsFrom.isAfter(_now());
    final finding = isPoster || isNews ? null : decided;
    final text = facts.text;
    final saved = row['safety'] as String?;
    return <String, Object?>{
      'shelf': finding?.shelf.name,
      'confidence': finding?.confidence,
      'reasons': finding?.reasons.map((r) => r.name).join(' '),
      'guards': finding?.guards.map((g) => g.name).join(' '),
      'festival_key': finding?.festivalKey,
      'ticked': (finding?.tickedInAdvance ?? false) ? 1 : 0,
      'offered': decided == null && _rules.isOldScreenshot(facts) ? 1 : 0,
      'poster_from': posterFrom?.millisecondsSinceEpoch,
      'news_from': newsFrom?.millisecondsSinceEpoch,
      // No look can give the tick that another reading holds.
      'second_look': switch (identical(by, facts)
          ? _rules.lookNeeded(facts)
          : LookNeeded.none) {
        LookNeeded.own => _isWaiting,
        LookNeeded.ofBest => _waitsForBest,
        LookNeeded.none =>
          mayBePoster &&
                      (_posters.needsLook(facts, decided) ||
                          _news.needsLook(facts, decided)) ||
                  row['is_wanted'] == 1 && saved != null && !_wasLookedAt(saved)
              ? _isWaiting
              : 0,
      },
      // Better rules can see a paper where older ones saw none.
      if (saved != null && text != null && SecondReading.isPaper(finding))
        ..._notes(
          facts.item,
          text,
          _safetyFromJson(saved, const <Guard>[]),
          _readingsFromJson(row['readings'] as String?),
        ),
    };
  }

  // Turning rows into objects and back.

  static const List<String> _itemColumns = <String>[
    'id',
    'source',
    'bytes',
    'width',
    'height',
    'arrived_at',
  ];

  static MediaItem _item(Map<String, Object?> row) => MediaItem(
    id: row['id']! as String,
    source: MediaSource.values.byName(row['source']! as String),
    bytes: row['bytes']! as int,
    width: row['width']! as int,
    height: row['height']! as int,
    addedAt: DateTime.fromMillisecondsSinceEpoch(row['arrived_at']! as int),
  );

  static const List<String> _printColumns = <String>[
    'id',
    'hash',
    'colours',
    'aspect_ratio',
  ];

  static ImageFingerprint _print(Map<String, Object?> row) => ImageFingerprint(
    hash: row['hash']! as int,
    colours: Uint8List.fromList(zlib.decode(row['colours']! as Uint8List)),
    aspectRatio: (row['aspect_ratio']! as num).toDouble(),
  );

  static CopyPlace? _place(Map<String, Object?> row) {
    final group = row['copy_group'] as String?;
    if (group == null) return null;
    return (
      group: group,
      isBest: row['best_copy'] == 1,
      sameBytes: row['same_bytes'] == 1,
    );
  }

  static List<T> _named<T extends Enum>(List<T> values, Object? names) => <T>[
    for (final name in (names as String? ?? '').split(' '))
      if (name.isNotEmpty) values.byName(name),
  ];

  static String _readingsToJson(List<AgainWords> readings) => jsonEncode([
    for (final one in readings) [one.text, one.seesUnread, one.hasUnread],
  ]);

  static List<AgainWords> _readingsFromJson(String? json) => <AgainWords>[
    if (json != null)
      for (final one in jsonDecode(json) as List<Object?>)
        if (one case [
          final String text,
          final bool seesUnread,
          final bool hasUnread,
        ])
          (text: text, seesUnread: seesUnread, hasUnread: hasUnread),
  ];

  static String _safetyToJson(SafetyFacts safety) => jsonEncode({
    'guards': [for (final guard in safety.guards) guard.name],
    'camera': safety.hasCameraDetails,
    'unread': safety.hasUnreadWords,
    'strange': safety.seesUnreadWriting,
    'person': safety.showsPerson,
    'twice': safety.lookedTwice,
    'poster': safety.looksDesignedAround,
    'faces': [
      for (final f in safety.faces) [f.left, f.top, f.right, f.bottom],
    ],
    'flat': safety.look.flatShare,
    'plain': safety.look.isPlainAndLight,
    'page': safety.look.isPage,
  });

  /// [own] are the guards that can change at any time: a favourite, and Keep.
  static SafetyFacts _safetyFromJson(String json, List<Guard> own) {
    final map = jsonDecode(json) as Map<String, Object?>;
    return SafetyFacts(
      guards: <Guard>[
        ...own,
        for (final name in map['guards']! as List<Object?>)
          Guard.values.byName(name! as String),
      ],
      hasCameraDetails: map['camera'] as bool?,
      hasUnreadWords: map['unread'] as bool? ?? false,
      seesUnreadWriting: map['strange'] as bool? ?? false,
      showsPerson: map['person'] as bool? ?? false,
      lookedTwice: map['twice'] as bool? ?? false,
      looksDesignedAround: map['poster'] as bool? ?? false,
      faces: <FaceBox>[
        for (final face in map['faces']! as List<Object?>)
          if ((face! as List<Object?>).cast<num>() case [
            final left,
            final top,
            final right,
            final bottom,
          ])
            FaceBox(
              left: left.toDouble(),
              top: top.toDouble(),
              right: right.toDouble(),
              bottom: bottom.toDouble(),
            ),
      ],
      look: ImageLook(
        flatShare: (map['flat']! as num).toDouble(),
        isPlainAndLight: map['plain']! as bool,
        isPage: map['page']! as bool,
      ),
    );
  }

  static int _int(List<Map<String, Object?>> rows, String column) =>
      rows.single[column] as int? ?? 0;

  static String _marks(List<String> ids) =>
      List<String>.filled(ids.length, '?').join(', ');

  /// SQLite takes at most 999 values in one question on older phones.
  static Iterable<List<String>> _parts(List<String> ids) sync* {
    for (var from = 0; from < ids.length; from += 200) {
      yield ids.skip(from).take(200).toList();
    }
  }
}
