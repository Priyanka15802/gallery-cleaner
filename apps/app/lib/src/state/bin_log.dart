import 'phone_notes.dart';

/// The ids this app moved to the bin and that are still there. The engine can
/// restore ids but cannot list them, so the app has to remember them, also
/// after a restart.
class BinLog {
  BinLog(this._notes);

  static const String _key = 'moved_to_bin';

  /// The ones among them that are videos, so that the bin can call them so.
  static const String _videosKey = 'videos_moved_to_bin';

  final PhoneNotes _notes;
  final Set<String> _ids = <String>{};
  final Set<String> _videos = <String>{};
  late final Future<void> _ready = _read();

  /// In the order they were moved.
  Future<List<String>> ids() async {
    await _ready;
    return List<String>.unmodifiable(_ids);
  }

  /// The videos among [ids].
  Future<Set<String>> videoIds() async {
    await _ready;
    return Set<String>.unmodifiable(_videos);
  }

  Future<void> moved(Iterable<String> ids, {bool videos = false}) async {
    await _ready;
    _ids.addAll(ids);
    if (videos) _videos.addAll(ids);
    await _write();
  }

  Future<void> left(Iterable<String> ids) async {
    await _ready;
    final gone = ids.toSet();
    _ids.removeAll(gone);
    _videos.removeAll(gone);
    await _write();
  }

  /// The bin holds nothing of ours any more.
  Future<void> clear() async {
    await _ready;
    if (_ids.isEmpty && _videos.isEmpty) return;
    _ids.clear();
    _videos.clear();
    await _write();
  }

  Future<void> _read() async {
    try {
      final saved = await _notes.read(_key);
      if (saved != null) _ids.addAll(saved.split('\n'));
      final videos = await _notes.read(_videosKey);
      if (videos != null) _videos.addAll(videos.split('\n'));
      _videos.retainAll(_ids);
    } on Exception {
      // Without the list the images are still safe in the phone's own bin.
    }
  }

  Future<void> _write() async {
    try {
      await _notes.write(_key, _ids.isEmpty ? null : _ids.join('\n'));
      await _notes.write(
        _videosKey,
        _videos.isEmpty ? null : _videos.join('\n'),
      );
    } on Exception {
      // The list still works until the app closes.
    }
  }
}
