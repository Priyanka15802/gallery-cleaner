import 'dart:async';
import 'dart:math';

import 'package:contracts/contracts.dart';
import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart' show DatabaseException;

import '../scan/scan_store.dart';
import '../scan/without_values.dart';
import 'bin_messages.g.dart';
import 'phone_bin.dart';

/// Moves images to the phone's bin, and remembers which ones we moved. Images
/// that the person or another app put there are never touched.
final class Bin {
  Bin({
    required this.phone,
    required this.store,
    required this.seesEverything,
    this.now = DateTime.now,
  });

  final PhoneBin phone;
  final Future<ScanStore> Function() store;

  /// Whether we may see every image. If not, one that we cannot find may still
  /// be there.
  final Future<bool> Function() seesEverything;
  final DateTime Function() now;

  /// Both phones empty their bin by themselves after this time.
  static const Duration keptFor = Duration(days: 30);

  /// The phone may still carry out a yes when its question has long gone from the
  /// screen, or the question is still open although the app was closed. So a note
  /// about an image that is in the gallery stays for this time.
  static const Duration mayStillMove = Duration(minutes: 10);

  /// How long the phone has to go on with it after its answer.
  static const Duration _aMoment = Duration(milliseconds: 250);
  static const int _moments = 4;

  Future<void> _last = Future<void>.value();

  /// One after the other. Otherwise the bin could be read while the phone is
  /// still asking about it.
  Future<T> _inTurn<T>(Future<T> Function() work) {
    final result = _last.then((_) => work());
    _last = result.then<void>((_) {}, onError: (_) {});
    return result;
  }

  /// What [hearOf] took out of our notes, as the person last saw it here. They
  /// may have ticked it before, and it must not move as something else.
  final Map<String, SavedFile> _dropped = <String, SavedFile>{};

  Future<BinResult> moveIn(List<String> ids) => _inTurn(() async {
    final store = await this.store();
    final outcome = _Outcome();
    final wanted = ids.toSet().toList();
    for (final batch in _batches(wanted)) {
      final known = <String, SavedFile>{
        for (final id in batch) id: ?_dropped[id],
        ...await store.files(batch),
      };
      final ready = <SavedFile>[
        for (final file in await phone.look(batch))
          // A phone can number its images anew. Then this is another image
          // than the one the person saw.
          if (!file.inBin &&
              (known[file.id] == null || _same(known[file.id]!, file)))
            (
              id: file.id,
              name: file.name,
              // Older iPhones do not say it, but the scan has counted.
              bytes: file.bytes > 0 ? file.bytes : known[file.id]?.bytes ?? 0,
            ),
      ];
      outcome.failed.addAll(_without(batch, ready));
      if (ready.isEmpty) continue;
      // Noted first, so that we still know them if the app is closed while the
      // phone is asking.
      if (!await _note(() => store.noteAsked(ready, now()))) {
        outcome.add(ready, const <SavedFile>[], BinAnswer.noAnswer);
        break;
      }
      final answer = await _ask(phone.moveIn, ready);
      final done = await _lookUntilStill(
        ready,
        answer,
        (found) => found?.inBin ?? answer == BinAnswer.yes,
      );
      await _note(() => store.markMoved(_ids(done)));
      // Android may still move some, whatever the answer was, so the notes stay.
      // [_settle] drops them later.
      if (!phone.isOpenToApps) {
        await _note(() => store.leaveBin(_without(_ids(ready), done)));
      }
      if (!outcome.add(ready, done, answer)) break;
    }
    return outcome.result(wanted);
  });

  Future<BinResult> bringBack(List<String> ids) => _inTurn(() async {
    final store = await this.store();
    final outcome = _Outcome();
    final wanted = ids.toSet();
    final ready = <SavedFile>[
      for (final file in (await _settle(store)).seen)
        if (wanted.contains(file.id)) file,
    ];
    outcome.failed.addAll(_without(wanted, ready));
    for (final batch in _batches(ready)) {
      final answer = await _ask(phone.bringBack, batch);
      final done = await _lookUntilStill(
        batch,
        answer,
        (found) => !(found?.inBin ?? answer != BinAnswer.yes),
      );
      await _note(() => store.leaveBin(_ids(done)));
      if (!outcome.add(batch, done, answer)) break;
    }
    return outcome.result(wanted);
  });

  /// Deletes for good what we moved, and nothing else that is in the bin.
  Future<BinResult> empty() => _inTurn(() async {
    final store = await this.store();
    final outcome = _Outcome();
    final (:seen, :unseen) = await _settle(store);
    outcome.failed.addAll(_ids(unseen));
    final wanted = <String>{..._ids(seen), ..._ids(unseen)};
    var isFirst = true;
    for (var batch in _batches(seen)) {
      if (!isFirst) {
        // The last question may have been open for long, and the person can
        // bring an image back in another app meanwhile. It is theirs again.
        final inside = _ids((await _settle(store)).seen).toSet();
        wanted.removeAll(
          _ids(batch).where((id) => !inside.contains(id)).toList(),
        );
        batch = <SavedFile>[
          for (final file in batch)
            if (inside.contains(file.id)) file,
        ];
        if (batch.isEmpty) continue;
      }
      isFirst = false;
      final answer = await _ask(phone.deleteForGood, batch);
      final done = await _lookUntilStill(
        batch,
        answer,
        (found) => found == null,
      );
      await _note(() => store.forget(_ids(done)));
      if (!outcome.add(batch, done, answer)) break;
    }
    return outcome.result(wanted);
  });

  Future<BinState> state() => _inTurn(() async {
    final (:seen, :unseen) = await _settle(await store());
    final inside = <SavedFile>[...seen, ...unseen];
    return BinState(
      count: inside.length,
      bytes: _sum(inside),
      canRestoreInApp: phone.isOpenToApps,
      canEmptyInApp: phone.isOpenToApps,
    );
  });

  /// Brings our notes in line with the phone: the person may have emptied the
  /// bin or brought images back in another app.
  Future<void> settle() => _inTurn(() async => await _settle(await store()));

  /// Learns what the person did to these in another app since the last search:
  /// one may have left the gallery, look different, or be a favourite now.
  /// Without this, a copy would stay ticked although the one that stays is gone.
  /// True when our notes have changed.
  Future<bool> hearOf(Iterable<String> ids) async {
    final store = await this.store();
    final known = await store.listed(ids.toList());
    if (known.isEmpty) return false;
    final now = await phone.stillThere(known);
    // More likely the phone does not let us see any than that all are gone. It
    // then moves none of them either.
    if (now.isEmpty) return false;
    final left = <String, SavedFile>{
      for (final (:id, :name, :bytes, changedAt: _, isFavourite: _) in known)
        if (!now.containsKey(id)) id: (id: id, name: name, bytes: bytes),
    };
    final gone = left.keys.toSet();
    final favourites = <String>[
      for (final file in known)
        if (!file.isFavourite && (now[file.id] ?? false)) file.id,
    ];
    if (gone.isEmpty && favourites.isEmpty) return false;
    if (gone.isNotEmpty) {
      _dropped.addAll(left);
      final notes = await store.binNotes();
      // We asked to move this ourselves, and it may be in our bin by now.
      if (notes.any((note) => gone.contains(note.file.id))) await settle();
      await store.noteLeft(<String>[
        for (final file in await store.listed(gone.toList())) file.id,
      ]);
    }
    await store.noteFavourites(favourites);
    return true;
  }

  Future<({List<SavedFile> seen, List<SavedFile> unseen})> _settle(
    ScanStore store,
  ) async {
    final seen = <SavedFile>[];
    final unseen = <SavedFile>[];
    final notes = await store.binNotes();
    if (notes.isEmpty) return (seen: seen, unseen: unseen);
    final files = await _look(notes.map((n) => n.file).toList());
    final allSeen = await seesEverything();
    final moved = <String>[];
    final back = <String>[];
    final gone = <String>[];
    for (final (:file, :at, moved: isMoved) in notes) {
      final found = files[file.id];
      if (found == null) {
        final isGone = phone.isOpenToApps
            ? allSeen
            : now().difference(at) > keptFor;
        if (isGone) {
          gone.add(file.id);
        } else {
          unseen.add(file);
          moved.add(file.id);
        }
      } else if (!found.inBin) {
        if (isMoved || now().difference(at) > mayStillMove) back.add(file.id);
      } else if (_same(file, found)) {
        seen.add(file);
        moved.add(file.id);
      } else {
        // The number belongs to another image now. It is not ours to delete.
        gone.add(file.id);
      }
    }
    await _note(() => store.markMoved(moved));
    await _note(() => store.leaveBin(back));
    await _note(() => store.forget(gone));
    return (seen: seen, unseen: unseen);
  }

  /// The [files] with which the phone has done what it was asked, as [isDone]
  /// tells from what it says about each.
  ///
  /// Android also says no when somebody goes back, or opens the app anew, after
  /// they allowed it: the question ends, and the phone goes on moving. A maker's
  /// own question may say yes before anything has moved. So this waits until
  /// nothing has changed for a moment, unless all is done at once.
  Future<List<SavedFile>> _lookUntilStill(
    List<SavedFile> files,
    BinAnswer answer,
    bool Function(FileInBin? found) isDone,
  ) async {
    final mayGoOn = answer != BinAnswer.noAnswer && phone.isOpenToApps;
    var before = 0;
    var still = 0;
    while (true) {
      final seen = await _look(files);
      final done = <SavedFile>[
        for (final file in files)
          if (isDone(seen[file.id])) file,
      ];
      still = done.length == before ? still + 1 : 0;
      before = done.length;
      if (!mayGoOn || still > _moments || done.length == files.length) {
        return done;
      }
      await Future<void>.delayed(_aMoment);
    }
  }

  Future<Map<String, FileInBin>> _look(List<SavedFile> files) async =>
      <String, FileInBin>{
        for (final file in await phone.look(_ids(files))) file.id: file,
      };

  /// Whether we could write it down. A full phone must still be able to empty
  /// its bin, so only [ScanStore.noteAsked] stops anything when this is false.
  /// The next [_settle] looks at the phone and puts the other notes right.
  static Future<bool> _note(Future<void> Function() write) async {
    try {
      await write();
      return true;
    } on DatabaseException catch (error, stack) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: withoutValues(error),
          stack: stack,
          library: 'engine',
          context: ErrorDescription('while noting what is in the bin'),
        ),
      );
      return false;
    }
  }

  /// When the phone refuses the question itself, these images have failed, and
  /// the person is told so.
  Future<BinAnswer> _ask(
    Future<BinAnswer> Function(List<String>) question,
    List<SavedFile> files,
  ) async {
    try {
      return await question(_ids(files));
    } catch (error, stack) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: withoutValues(error),
          stack: stack,
          library: 'engine',
          context: ErrorDescription('while asking the phone about its bin'),
        ),
      );
      return BinAnswer.noAnswer;
    }
  }

  /// Some phones keep a longer name while an image is in the bin. Older iPhones
  /// do not say the size.
  static bool _same(SavedFile saved, FileInBin found) =>
      (found.bytes == 0 || saved.bytes == found.bytes) &&
      found.name.endsWith(saved.name);

  Iterable<List<T>> _batches<T>(List<T> all) sync* {
    for (var from = 0; from < all.length; from += phone.batchSize) {
      yield all.sublist(from, min(all.length, from + phone.batchSize));
    }
  }
}

List<String> _ids(List<SavedFile> files) => <String>[
  for (final file in files) file.id,
];

List<String> _without(Iterable<String> ids, List<SavedFile> files) {
  final others = _ids(files).toSet();
  return <String>[
    for (final id in ids)
      if (!others.contains(id)) id,
  ];
}

int _sum(List<SavedFile> files) => files.fold(0, (sum, f) => sum + f.bytes);

/// Adds up the batches.
final class _Outcome {
  final List<SavedFile> changed = <SavedFile>[];
  final Set<String> failed = <String>{};
  bool _saidNo = false;
  bool _stopped = false;

  /// Whether to go on with the next batch.
  bool add(List<SavedFile> asked, List<SavedFile> done, BinAnswer answer) {
    changed.addAll(done);
    if (answer == BinAnswer.no) {
      _saidNo = true;
      return false;
    }
    failed.addAll(_without(_ids(asked), done));
    _stopped = answer == BinAnswer.noAnswer;
    return !_stopped;
  }

  /// After a no, the images the person was not asked about have not failed.
  BinResult result(Iterable<String> wanted) => BinResult(
    changedIds: _ids(changed),
    failedIds: _stopped ? _without(wanted, changed) : failed.toList(),
    bytes: _sum(changed),
    cancelledByPerson: _saidNo,
  );
}
