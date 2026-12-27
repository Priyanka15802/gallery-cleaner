import 'package:contracts/contracts.dart';
import 'package:flutter/foundation.dart';

import 'phone_notes.dart';

/// One of the person's own photos, ready to be shown.
final class KeptPhoto {
  const KeptPhoto(this.item, this.picture);

  final MediaItem item;
  final Uint8List picture;

  String get id => item.id;
  int get year => item.addedAt.year;
}

/// "You kept this one": one of the person's own photos on Done, once a day at
/// most.
///
/// The photo is looked for while the person goes through a shelf, so that it is
/// there when Done opens. One that comes later is not shown, or it would push
/// away what the person is about to tap.
class KeptPhotoController extends ChangeNotifier {
  KeptPhotoController(EngineApi engine, this._notes, this._now)
    : _engine = engine,
      _memory = engine is MemoryApi ? engine as MemoryApi : null;

  static const String _offKey = 'kept_photo_off';
  static const String _unwantedKey = 'kept_photo_unwanted';

  /// One line for each photo that was shown: the day and its id.
  static const String _shownKey = 'kept_photo_shown';

  /// A photo comes back a year later at the earliest. The phone need not
  /// remember it for longer than its week lasts.
  static const int _rememberDays = 30;

  /// How many photos that the phone cannot open are passed over.
  static const int _tries = 3;

  final EngineApi _engine;
  final MemoryApi? _memory;
  final PhoneNotes _notes;
  final DateTime Function() _now;

  final Set<String> _unwanted = <String>{};
  final Map<String, DateTime> _shown = <String, DateTime>{};
  bool _on = true;
  bool _disposed = false;
  late final Future<void> _ready = _read();

  KeptPhoto? _next;

  /// Which fetch counts. An older one that answers late is forgotten.
  int _fetch = 0;

  /// The fetch that counts has not answered yet.
  bool _looking = false;

  /// This engine knows own photos.
  bool get exist => _memory != null;

  bool get on => _on;

  Future<void> load() => _ready;

  Future<void> choose({required bool on}) async {
    await _ready;
    _on = on;
    if (!on) _drop();
    _tell();
    await _write(_offKey, on ? null : 'yes');
  }

  /// A shelf was opened. Looks for a photo to show on Done, unless one was
  /// shown today already or the person wants none.
  ///
  /// Whoever goes from shelf to shelf starts one search, not one for each. A
  /// photo that was ready is looked for anew: it may have left the gallery.
  Future<void> prepare() async {
    if (!exist || _looking) return;
    _drop();
    final mine = _fetch;
    _looking = true;
    await _ready;
    final found = _on && !_shownToday
        ? await _find(() => mine == _fetch)
        : null;
    if (mine != _fetch) return;
    _looking = false;
    _next = found;
  }

  /// [ids] went to the bin, so Done opens now. A search that has not answered
  /// is too late, and could still find one of them.
  void moved(Iterable<String> ids) {
    if (_looking || ids.contains(_next?.id)) _drop();
  }

  /// The photo that is ready now, if there is one. It is handed out once.
  KeptPhoto? take() {
    final photo = _next;
    _drop();
    return _on ? photo : null;
  }

  /// The person sees [photo] now.
  Future<void> shown(KeptPhoto photo) async {
    await _ready;
    _shown[photo.id] = _today;
    await _write(
      _shownKey,
      _shown.entries
          .map((e) => '${e.value.toIso8601String().substring(0, 10)} ${e.key}')
          .join('\n'),
    );
  }

  /// Never shows [photo] again, and gives another one. Null: there is none.
  Future<KeptPhoto?> another(KeptPhoto photo) async {
    await _ready;
    _unwanted.add(photo.id);
    await _write(_unwantedKey, _unwanted.join('\n'));
    final mine = _fetch;
    final found = await _find(() => mine == _fetch);
    return _on ? found : null;
  }

  /// Back to the start. The notes themselves are erased by the caller.
  Future<void> forget() async {
    await _ready;
    _drop();
    _unwanted.clear();
    _shown.clear();
    _on = true;
    _tell();
  }

  void _drop() {
    _fetch++;
    _looking = false;
    _next = null;
  }

  DateTime get _today {
    final now = _now();
    // Without summer time, every day is 24 hours long.
    return DateTime.utc(now.year, now.month, now.day);
  }

  bool get _shownToday => _shown.containsValue(_today);

  /// The engine looks for one at a time, and a new call ends the one before. So
  /// a look that is not [wanted] any more never asks again.
  Future<KeptPhoto?> _find(bool Function() wanted) async {
    final today = _today;
    _shown.removeWhere(
      (_, day) => today.difference(day).inDays.abs() > _rememberDays,
    );
    final without = <String>{..._unwanted, ..._shown.keys};
    final now = _now();
    try {
      for (var i = 0; i < _tries && wanted(); i++) {
        final item = await _memory!.ownPhoto(now, without: without);
        // "This week in" this very year would make no sense.
        if (item == null || item.addedAt.year >= now.year) return null;
        // The engine was asked to leave these out.
        if (without.contains(item.id)) return null;
        // Others may be looking at Done, so nothing but a photo that the
        // camera took is ever shown there, whatever the engine says.
        if (item.source != MediaSource.camera || item.isVideo) {
          without.add(item.id);
          continue;
        }
        final picture = await _engine.thumbnail(item.id, size: 1024);
        if (picture != null) return KeptPhoto(item, picture);
        without.add(item.id);
      }
    } on Exception {
      // Done does without.
    }
    return null;
  }

  Future<void> _read() async {
    try {
      _on = await _notes.read(_offKey) == null;
      final unwanted = await _notes.read(_unwantedKey);
      if (unwanted != null) _unwanted.addAll(unwanted.split('\n'));
      final shown = await _notes.read(_shownKey);
      for (final line in shown?.split('\n') ?? const <String>[]) {
        final day = DateTime.tryParse('${line.split(' ').first}T00:00:00Z');
        if (day != null) _shown[line.substring(line.indexOf(' ') + 1)] = day;
      }
    } on Exception {
      // Without its notes the app could show what the person never wants to
      // see again. So it shows nothing until the next start.
      _on = false;
    }
    _tell();
  }

  Future<void> _write(String key, String? value) async {
    try {
      await _notes.write(key, value);
    } on Exception {
      // It still holds until the app closes.
    }
  }

  void _tell() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
