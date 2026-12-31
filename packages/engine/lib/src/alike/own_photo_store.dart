import 'package:contracts/contracts.dart';
import 'package:sqflite/sqflite.dart';

import '../scan/reading_order.dart';
import 'moment_print.dart';
import 'moment_taken.dart';

/// Why a photo may be of no use.
enum PoorPhoto { no, blurred, dark }

/// What was seen on one photo.
typedef SeenPhoto = ({
  String id,
  double sharpness,
  PoorPhoto poor,

  /// Null until somebody has looked for people.
  bool? hasPerson,

  /// It may be a photo of a paper, or something can be read on it.
  bool mayMatter,
});

/// One of the person's own photos, with what is known about it.
final class OwnPhotoFacts {
  const OwnPhotoFacts({
    required this.item,
    required this.taken,
    required this.isDone,
    required this.isGivenUp,
    required this.moment,
    required this.frame,
    required this.sharpness,
    required this.poor,
    required this.hasPerson,
    required this.mayMatter,
    required this.isKept,
    required this.isFavourite,
    required this.isLeftAlone,
  });

  /// `addedAt` is when it was taken, as far as anybody knows.
  final MediaItem item;
  final MomentTaken? taken;

  final bool isDone;

  /// It was opened several times and never gave an answer.
  final bool isGivenUp;

  /// Equal for shots of one moment. Null when it never had one beside it. The
  /// last one that is left keeps it.
  final String? moment;

  /// Which part of its moment it shows.
  final Frame? frame;
  final double sharpness;
  final PoorPhoto poor;
  final bool? hasPerson;
  final bool mayMatter;
  final bool isKept;
  final bool isFavourite;

  /// Edited, filed in an album, or brought back from the bin.
  final bool isLeftAlone;
}

/// What is remembered about the person's own photos, in the same database as
/// the images. Open it through `ScanStore.ownShots`.
final class OwnPhotoStore {
  OwnPhotoStore(this._db);

  final Database _db;

  /// Raise it when the look becomes better, and every photo is looked at again.
  static const int _look = 2;

  static const int _mostTries = 3;

  /// Has no part in `ScanStore.version`, as with the videos.
  static Future<void> create(Database db) async {
    await db.execute('''
    CREATE TABLE IF NOT EXISTS own_photos (
      id TEXT PRIMARY KEY,
      name TEXT NOT NULL,
      changed_at INTEGER NOT NULL,
      seen_by INTEGER NOT NULL DEFAULT 0,
      tries INTEGER NOT NULL DEFAULT 0,
      sharpness REAL NOT NULL DEFAULT 0,
      poor TEXT,
      person INTEGER,
      may_matter INTEGER NOT NULL DEFAULT 0,
      moment TEXT,
      frame TEXT
    )''');
    // Of the first build that had this table. What it knows of moments stays, or
    // a last shot would be offered as a blurred one.
    final columns = await db.rawQuery('PRAGMA table_info(own_photos)');
    if (columns.every((column) => column['name'] != 'frame')) {
      await db.execute('ALTER TABLE own_photos ADD COLUMN frame TEXT');
    }
  }

  /// An Android phone's camera has a folder of its own. An iPhone's list cannot
  /// tell every photo from the camera, but the search has opened the others and
  /// seen the camera's details.
  static String _isOwn({required bool isIphone}) => isIphone
      ? """
        i.folder = '' AND (i.source = '${MediaSource.camera.name}' OR
          i.source = '${MediaSource.other.name}' AND
          i.guards LIKE '%${Guard.takenWithCamera.name}%')"""
      : "i.source = '${MediaSource.camera.name}'";

  static String _isIn(String table) =>
      '''
      (EXISTS (SELECT 1 FROM $table t WHERE t.id = i.id) OR
       EXISTS (SELECT 1 FROM $table t WHERE i.bytes > 0
         AND t.name = i.name AND t.bytes = i.bytes))''';

  /// Every photo from the camera that is in the gallery. With [onlyFound] those
  /// that may be offered.
  Future<List<OwnPhotoFacts>> all({
    required bool isIphone,
    bool onlyFound = false,
  }) => _db.readTransaction((txn) async {
    final crowded = <int>{
      if (!isIphone)
        for (final row in await txn.rawQuery(
          '''
          SELECT minute FROM crowded_minutes UNION
          SELECT added_at / ${Duration.millisecondsPerMinute} AS minute
          FROM images GROUP BY minute HAVING count(*) >= ?''',
          [ReadingOrder.crowd],
        ))
          row['minute']! as int,
    };
    final photos = <OwnPhotoFacts>[];
    var after = 0;
    while (true) {
      // In parts, because an Android cursor holds only two megabytes.
      final rows = await txn.rawQuery(
        '''
        SELECT i.rowid AS place, i.id, i.name, i.bytes, i.width, i.height,
          i.added_at, i.arrived_at, i.changed_at, i.favourite, i.own_album,
          o.seen_by, o.tries, o.sharpness, o.poor, o.person, o.may_matter,
          o.moment, o.frame,
          ${_isIn('kept')} AS is_kept,
          ${_isIn('brought_back')} AS was_brought_back
        FROM images i ${onlyFound ? '' : 'LEFT '}JOIN own_photos o
          ON o.id = i.id AND o.name = i.name AND o.changed_at = i.changed_at
        WHERE i.rowid > ? AND ${_isOwn(isIphone: isIphone)}
          AND i.id NOT IN (SELECT id FROM bin WHERE moved = 1)
          ${onlyFound ? _found : ''}
        ORDER BY i.rowid LIMIT 1000''',
        [after],
      );
      for (final row in rows) {
        photos.add(_facts(row, crowded, isIphone: isIphone));
      }
      if (rows.length < 1000) return photos;
      after = rows.last['place']! as int;
    }
  });

  static final String _found =
      "AND o.seen_by = $_look AND "
      "(o.moment IS NOT NULL OR o.poor <> '${PoorPhoto.no.name}')";

  static OwnPhotoFacts _facts(
    Map<String, Object?> row,
    Set<int> crowded, {
    required bool isIphone,
  }) {
    DateTime time(String column) =>
        DateTime.fromMillisecondsSinceEpoch(row[column]! as int);
    final name = row['name']! as String;
    final addedAt = time('added_at'), changedAt = time('changed_at');
    final taken = isRaw(name)
        ? null
        : isIphone
        ? (at: addedAt, clock: byThePhone)
        : momentTaken(
            name: name,
            addedAt: addedAt,
            changedAt: changedAt,
            isCrowded: crowded.contains(ReadingOrder.minuteOf(addedAt)),
          );
    final isDone = row['seen_by'] == _look;
    final person = row['person'] as int?;
    return OwnPhotoFacts(
      taken: taken,
      isDone: isDone,
      isGivenUp: !isDone && (row['tries'] as int? ?? 0) >= _mostTries,
      moment: isDone ? row['moment'] as String? : null,
      frame: isDone ? _frameFrom(row['frame'] as String?) : null,
      sharpness: (row['sharpness'] as num? ?? 0).toDouble(),
      poor: PoorPhoto.values.byName(
        row['poor'] as String? ?? PoorPhoto.no.name,
      ),
      hasPerson: person == null ? null : person == 1,
      mayMatter: row['may_matter'] == 1,
      isKept: row['is_kept'] == 1,
      isFavourite: row['favourite'] == 1,
      isLeftAlone:
          isRaw(name) ||
          row['own_album'] == 1 ||
          row['was_brought_back'] == 1 ||
          isEdited(
            name: name,
            addedAt: addedAt,
            changedAt: changedAt,
            listKnowsEdits: isIphone,
          ),
      item: MediaItem(
        id: row['id']! as String,
        // An iPhone's list does not say it for each of them.
        source: MediaSource.camera,
        bytes: row['bytes']! as int,
        width: row['width']! as int,
        height: row['height']! as int,
        addedAt: switch (taken) {
          null => time('arrived_at'),
          (:final at, clock: byThePhone) => at,
          // What the name says is the time on a clock, wherever that hung.
          (:final at, clock: _) => DateTime(
            at.year,
            at.month,
            at.day,
            at.hour,
            at.minute,
            at.second,
          ),
        },
      ),
    );
  }

  static Frame? _frameFrom(String? text) {
    if (text == null) return null;
    final [left, top, right, bottom, compared] = <double>[
      for (final side in text.split(' ')) double.parse(side),
    ];
    return (
      left: left,
      top: top,
      right: right,
      bottom: bottom,
      isCompared: compared == 1,
    );
  }

  static String? _asText(Frame? frame) => switch (frame) {
    null => null,
    (:final left, :final top, :final right, :final bottom, :final isCompared) =>
      <String>[
        for (final side in <double>[left, top, right, bottom])
          side.toStringAsFixed(1),
        isCompared ? '1' : '0',
      ].join(' '),
  };

  /// Before a photo is opened. One that closes the app is then left alone after
  /// a few times.
  Future<void> start(String id) => _db.rawInsert(
    '''
    INSERT INTO own_photos (id, name, changed_at, tries)
    SELECT id, name, changed_at, 1 FROM images WHERE id = ?1
    ON CONFLICT (id) DO UPDATE SET
      tries = CASE WHEN name = excluded.name AND
        changed_at = excluded.changed_at THEN tries + 1 ELSE 1 END,
      seen_by = CASE WHEN name = excluded.name AND
        changed_at = excluded.changed_at THEN seen_by ELSE 0 END,
      name = excluded.name, changed_at = excluded.changed_at''',
    [id],
  );

  /// It was not the photo's fault that there is no answer.
  Future<void> giveBack(String id) => _db.rawUpdate(
    'UPDATE own_photos SET tries = max(0, tries - 1) WHERE id = ?',
    [id],
  );

  /// Photos that were taken one after the other are saved together, with the
  /// moments that they belong to.
  ///
  /// One that has nothing beside it any more stays the last shot of its moment,
  /// so that it is never taken for a photo that was always alone. When another shot
  /// of that moment was looked at with it and no longer looks the same, or the
  /// moment's name now belongs to others, it gets a moment of its own.
  Future<void> save(
    List<SeenPhoto> photos,
    Map<String, String> moments,
    Map<String, Frame> frames,
  ) => _db.transaction((txn) async {
    final before = <String, String>{};
    for (final photo in photos) {
      final rows = await txn.rawQuery(
        // One that has changed since is another picture.
        'SELECT moment FROM own_photos '
        'WHERE id = ? AND seen_by > 0 AND moment IS NOT NULL',
        [photo.id],
      );
      if (rows.isNotEmpty) {
        before[photo.id] = rows.single['moment']! as String;
      }
    }
    final lookedAt = <String, int>{};
    for (final moment in before.values) {
      lookedAt[moment] = (lookedAt[moment] ?? 0) + 1;
    }
    final taken = moments.values.toSet();
    String? lastOf(String id) => switch (before[id]) {
      null => null,
      final moment when lookedAt[moment] == 1 && !taken.contains(moment) =>
        moment,
      _ => 'last $id',
    };
    final batch = txn.batch();
    for (final photo in photos) {
      batch.update(
        'own_photos',
        {
          'seen_by': _look,
          'tries': 0,
          'sharpness': photo.sharpness,
          'poor': photo.poor.name,
          'person': switch (photo.hasPerson) {
            null => null,
            true => 1,
            false => 0,
          },
          'may_matter': photo.mayMatter ? 1 : 0,
          'moment': moments[photo.id] ?? lastOf(photo.id),
          'frame': _asText(frames[photo.id]),
        },
        where: 'id = ?',
        whereArgs: [photo.id],
      );
    }
    await batch.commit(noResult: true);
  });

  /// Forgets photos that have left the gallery.
  Future<void> tidy() => _db.rawDelete(
    'DELETE FROM own_photos WHERE id NOT IN (SELECT id FROM images)',
  );
}
