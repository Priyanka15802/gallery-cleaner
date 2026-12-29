import 'package:contracts/contracts.dart';

import 'phone_notes.dart';

/// What this app knows about images and the bin. The engine can restore ids
/// but cannot list them, so the app has to remember them, also after a restart.
class BinLog {
  BinLog(this._notes);

  final PhoneNotes _notes;
  final Set<String> _moved = <String>{};
  final Set<String> _unconfirmed = <String>{};
  final Set<String> _broughtBack = <String>{};

  /// The videos among [_moved] and [_unconfirmed], so that the bin can call
  /// them so.
  final Set<String> _videos = <String>{};
  late final Map<String, Set<String>> _lists = <String, Set<String>>{
    'moved_to_bin': _moved,
    'asked_to_move': _unconfirmed,
    'brought_back': _broughtBack,
    'videos_moved_to_bin': _videos,
  };

  /// The lists that the phone could not read yet. What it saved in them is not
  /// in memory, so they are never written over.
  late final Set<String> _unread = _lists.keys.toSet();

  /// Taken out of a list before it could be read, so that reading it later does
  /// not put them back.
  final Map<String, Set<String>> _takenOut = <String, Set<String>>{};

  /// The person took the tick off these and has not put it back, on whichever
  /// screen. Not ticked in advance again for as long as the app runs, and never
  /// written down.
  final Set<String> tickTakenOff = <String>{};

  /// In the bin for all we know, in the order they were moved.
  Future<List<String>> ids() async {
    await _read();
    return List<String>.unmodifiable(_moved);
  }

  /// The phone was asked to move these and never said what it did. They may be
  /// in the bin or in the gallery.
  Future<List<String>> unconfirmed() async {
    await _read();
    return List<String>.unmodifiable(_unconfirmed);
  }

  /// The videos among [ids] and [unconfirmed].
  Future<Set<String>> videoIds() async {
    await _read();
    return Set<String>.unmodifiable(_videos);
  }

  /// How many of those in [bin] are videos.
  Future<int> videosIn(BinState bin) async {
    await _read();
    return <String>[
      ..._moved,
      // Those the phone did not confirm count only if they seem to be there.
      if (bin.count > _moved.length) ..._unconfirmed,
    ].where(_videos.contains).length;
  }

  /// The person wanted these out of the bin again, so the app does not tick
  /// them any more.
  Future<Set<String>> broughtBack() async {
    await _read();
    return Set<String>.unmodifiable(_broughtBack);
  }

  /// Written down before the phone asks. If Android closes the app meanwhile,
  /// the answer never reaches us, but the images can still go to the bin.
  Future<void> asking(Iterable<String> ids, {bool videos = false}) async {
    await _read();
    if (videos) _videos.addAll(ids);
    _unconfirmed.addAll(ids.where((id) => !_moved.contains(id)));
    await _write();
  }

  /// [notMoved] are the ones that surely stayed in the gallery.
  Future<void> answered({
    required Iterable<String> moved,
    required Iterable<String> notMoved,
  }) async {
    await _read();
    _moved.addAll(moved);
    _takeOut('asked_to_move', <String>{...moved, ...notMoved});
    _dropVideos();
    await _write();
  }

  /// Back in the gallery, by the person's wish.
  Future<void> restored(Iterable<String> ids) async {
    await _read();
    _broughtBack.addAll(ids);
    _forget(ids);
    await _write();
  }

  Future<void> deleted(Iterable<String> ids) async {
    await _read();
    _forget(ids);
    await _write();
  }

  /// The phone deletes by itself what has been in its bin for 30 days, the
  /// oldest first, and tells nobody. [count] is how many of ours it still has.
  /// Forgets the oldest that are gone, as [isThere] says, and with them the
  /// unconfirmed ones that are gone, but only if what is left then is exactly
  /// what the bin holds. Otherwise nothing is sure and the lists stay as they
  /// are.
  Future<void> dropOldest(
    int count,
    Future<bool> Function(String id) isThere,
  ) async {
    await _read();
    if (_isUnread('moved_to_bin') || _isUnread('asked_to_move')) return;
    final moved = _moved.toList();
    final unconfirmed = _unconfirmed.toList();
    final all = moved.length + unconfirmed.length;
    if (count == 0 || count == moved.length || count >= all) return;
    final gone = <String>[];
    for (final id in moved) {
      if (await isThere(id)) break;
      gone.add(id);
      if (all - gone.length < count) return;
    }
    if (moved.length - gone.length != count) {
      for (final id in unconfirmed) {
        if (!await isThere(id)) gone.add(id);
      }
      if (all - gone.length != count) return;
    }
    await deleted(gone);
  }

  /// The bin holds nothing of ours. The phone may still be asking about the
  /// unconfirmed ones, so those stay.
  Future<void> binIsEmpty() async {
    await _read();
    if (_moved.isEmpty && !_isUnread('moved_to_bin')) return;
    _moved.clear();
    // Whatever was saved there is out of the bin too.
    _unread.remove('moved_to_bin');
    _dropVideos();
    await _write();
  }

  Future<void> clear() async {
    tickTakenOff.clear();
    await _read();
    for (final list in _lists.values) {
      list.clear();
    }
    _unread.clear();
    await _write();
  }

  void _forget(Iterable<String> ids) {
    final gone = ids.toSet();
    _takeOut('moved_to_bin', gone);
    _takeOut('asked_to_move', gone);
    _dropVideos();
  }

  void _takeOut(String key, Set<String> ids) {
    _lists[key]!.removeAll(ids);
    if (_isUnread(key)) (_takenOut[key] ??= <String>{}).addAll(ids);
  }

  void _dropVideos() {
    // A video can be in a list that is still to be read.
    if (_isUnread('moved_to_bin') || _isUnread('asked_to_move')) return;
    _videos.removeWhere(
      (id) => !_moved.contains(id) && !_unconfirmed.contains(id),
    );
  }

  bool _isUnread(String key) => _unread.contains(key);

  /// Reads the lists that are still to be read. One that fails is tried again
  /// the next time.
  Future<void> _read() async {
    for (final key in _unread.toList()) {
      final String? saved;
      try {
        saved = await _notes.read(key);
      } on Exception {
        // Without the list the images are still safe in the phone's own bin.
        continue;
      }
      // Somebody else may have read or cleared it in the meantime.
      if (!_unread.remove(key)) continue;
      final gone = _takenOut.remove(key) ?? const <String>{};
      final list = _lists[key]!;
      final since = list.toList();
      // What was saved is older, and the oldest stand first.
      list
        ..clear()
        ..addAll(<String>[
          for (final id in saved?.split('\n') ?? const <String>[])
            if (!gone.contains(id)) id,
        ])
        ..addAll(since);
    }
  }

  Future<void> _write() async {
    await _read();
    for (final MapEntry(:key, value: list) in _lists.entries) {
      if (_isUnread(key)) continue;
      try {
        await _notes.write(key, list.isEmpty ? null : list.join('\n'));
      } on Exception {
        // The list still works until the app closes.
      }
    }
  }
}
