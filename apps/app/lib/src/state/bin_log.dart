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
  late final Future<void> _ready = _read();

  /// In the bin for all we know, in the order they were moved.
  Future<List<String>> ids() async {
    await _ready;
    return List<String>.unmodifiable(_moved);
  }

  /// The phone was asked to move these and never said what it did. They may be
  /// in the bin or in the gallery.
  Future<List<String>> unconfirmed() async {
    await _ready;
    return List<String>.unmodifiable(_unconfirmed);
  }

  /// The videos among [ids] and [unconfirmed].
  Future<Set<String>> videoIds() async {
    await _ready;
    return Set<String>.unmodifiable(_videos);
  }

  /// How many of those in [bin] are videos.
  Future<int> videosIn(BinState bin) async {
    await _ready;
    return <String>[
      ..._moved,
      // Those the phone did not confirm count only if they seem to be there.
      if (bin.count > _moved.length) ..._unconfirmed,
    ].where(_videos.contains).length;
  }

  /// The person wanted these out of the bin again, so the app does not tick
  /// them any more.
  Future<Set<String>> broughtBack() async {
    await _ready;
    return Set<String>.unmodifiable(_broughtBack);
  }

  /// Written down before the phone asks. If Android closes the app meanwhile,
  /// the answer never reaches us, but the images can still go to the bin.
  Future<void> asking(Iterable<String> ids, {bool videos = false}) async {
    await _ready;
    if (videos) _videos.addAll(ids);
    _unconfirmed.addAll(ids.where((id) => !_moved.contains(id)));
    await _write();
  }

  /// [notMoved] are the ones that surely stayed in the gallery.
  Future<void> answered({
    required Iterable<String> moved,
    required Iterable<String> notMoved,
  }) async {
    await _ready;
    _moved.addAll(moved);
    _unconfirmed
      ..removeAll(moved.toSet())
      ..removeAll(notMoved.toSet());
    _dropVideos();
    await _write();
  }

  /// Back in the gallery, by the person's wish.
  Future<void> restored(Iterable<String> ids) async {
    await _ready;
    _broughtBack.addAll(ids);
    _forget(ids);
    await _write();
  }

  Future<void> deleted(Iterable<String> ids) async {
    await _ready;
    _forget(ids);
    await _write();
  }

  /// The phone deletes by itself what has been in its bin for 30 days, the
  /// oldest first, and tells nobody. [count] is how many of ours it still has.
  /// Forgets the others when [isThere] says that it was exactly the oldest that
  /// went. Otherwise the list stays as it is.
  Future<void> dropOldest(
    int count,
    Future<bool> Function(String id) isThere,
  ) async {
    await _ready;
    final gone = _moved.length - count;
    // The phone may have moved unconfirmed ones or not, so nothing is sure.
    if (count == 0 || gone <= 0 || _unconfirmed.isNotEmpty) return;
    final oldest = _moved.take(gone).toList();
    if (!await isThere(_moved.elementAt(gone))) return;
    for (final id in oldest) {
      if (await isThere(id)) return;
    }
    await deleted(oldest);
  }

  /// The bin holds nothing of ours. The phone may still be asking about the
  /// unconfirmed ones, so those stay.
  Future<void> binIsEmpty() async {
    await _ready;
    if (_moved.isEmpty) return;
    _moved.clear();
    _dropVideos();
    await _write();
  }

  Future<void> clear() async {
    await _ready;
    for (final list in _lists.values) {
      list.clear();
    }
    await _write();
  }

  void _forget(Iterable<String> ids) {
    final gone = ids.toSet();
    _moved.removeAll(gone);
    _unconfirmed.removeAll(gone);
    _dropVideos();
  }

  void _dropVideos() => _videos.removeWhere(
    (id) => !_moved.contains(id) && !_unconfirmed.contains(id),
  );

  Future<void> _read() async {
    for (final MapEntry(:key, value: list) in _lists.entries) {
      try {
        final saved = await _notes.read(key);
        if (saved != null) list.addAll(saved.split('\n'));
      } on Exception {
        // Without the list the images are still safe in the phone's own bin.
      }
    }
  }

  Future<void> _write() async {
    for (final MapEntry(:key, value: list) in _lists.entries) {
      try {
        await _notes.write(key, list.isEmpty ? null : list.join('\n'));
      } on Exception {
        // The list still works until the app closes.
      }
    }
  }
}
