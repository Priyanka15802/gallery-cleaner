import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'engine_api.dart';
import 'models.dart';

/// A pretend phone gallery. Same seed, same photos, every time.
///
/// Track B builds every screen on this, so it never waits for the real engine.
class FakeEngine implements EngineApi {
  FakeEngine({
    int count = 1200,
    int seed = 7,
    PhotoAccess startAccess = PhotoAccess.notAsked,
    this.answer = PhotoAccess.full,
    this.behavesLikeIPhone = false,
    this.personSaysNo = false,
    this.tick = const Duration(milliseconds: 30),
  })  : _access = startAccess,
        _all = _makeFindings(count, seed);

  /// What the person picks when the system asks for photo access.
  final PhotoAccess answer;

  /// iPhone apps cannot restore from the bin or empty it.
  final bool behavesLikeIPhone;

  /// Set to true to act out "Cancel" in the phone's own confirmation box.
  bool personSaysNo;

  /// Pause between progress updates. Use [Duration.zero] in tests.
  final Duration tick;

  PhotoAccess _access;
  List<Finding> _all;
  int _scanned = 0;
  bool _stop = false;
  final Set<String> _bin = <String>{};
  final Set<String> _gone = <String>{};

  bool get _canRead =>
      _access == PhotoAccess.full || _access == PhotoAccess.selectedOnly;

  /// Found so far and still in the gallery.
  Iterable<Finding> get _visible => _all.take(_scanned).where(
        (f) => !_bin.contains(f.item.id) && !_gone.contains(f.item.id),
      );

  @override
  Future<PhotoAccess> access() async => _access;

  @override
  Future<PhotoAccess> requestAccess() async {
    if (_access == PhotoAccess.notAsked) _access = answer;
    return _access;
  }

  @override
  Future<void> openSystemSettings() async {}

  @override
  Stream<ScanProgress> scan({bool fresh = false}) async* {
    if (!_canRead) {
      yield _progress(ScanStage.failed);
      return;
    }
    _stop = false;
    if (fresh) _scanned = 0;
    yield _progress(ScanStage.listing);
    final step = max(1, _all.length ~/ 60);
    while (_scanned < _all.length) {
      await Future<void>.delayed(tick);
      if (_stop) {
        yield _progress(ScanStage.cancelled);
        return;
      }
      _scanned = min(_all.length, _scanned + step);
      final early = _scanned < _all.length ~/ 5;
      yield _progress(early ? ScanStage.copies : ScanStage.reading);
    }
    yield _progress(ScanStage.done);
  }

  @override
  Future<void> cancelScan() async => _stop = true;

  @override
  Future<List<ShelfSummary>> shelves() async {
    final result = <ShelfSummary>[];
    for (final shelf in Shelf.values) {
      final items = _visible.where((f) => f.shelf == shelf).toList();
      if (items.isEmpty) continue;
      final ticked = items.where((f) => f.tickedInAdvance).toList();
      result.add(
        ShelfSummary(
          shelf: shelf,
          count: items.length,
          bytes: _sum(items),
          tickedCount: ticked.length,
          tickedBytes: _sum(ticked),
          coverIds: items.take(4).map((f) => f.item.id).toList(),
        ),
      );
    }
    result.sort((a, b) => b.bytes.compareTo(a.bytes));
    return result;
  }

  @override
  Future<List<FestivalSummary>> festivals() async {
    final groups = <String, List<Finding>>{};
    for (final f in _visible) {
      final key = f.festivalKey;
      if (key != null) groups.putIfAbsent(key, () => <Finding>[]).add(f);
    }
    final result = <FestivalSummary>[
      for (final entry in groups.entries)
        FestivalSummary(
          key: entry.key,
          count: entry.value.length,
          bytes: _sum(entry.value),
        ),
    ];
    result.sort((a, b) => b.bytes.compareTo(a.bytes));
    return result;
  }

  @override
  Future<List<Finding>> findings(
    Shelf shelf, {
    int offset = 0,
    int limit = 120,
    String? festivalKey,
  }) async {
    final items = _visible
        .where((f) => f.shelf == shelf)
        .where((f) => festivalKey == null || f.festivalKey == festivalKey)
        .toList()
      ..sort((a, b) => b.item.addedAt.compareTo(a.item.addedAt));
    return items.skip(offset).take(limit).toList();
  }

  @override
  Future<Uint8List?> thumbnail(String id, {int size = 256}) async =>
      _gone.contains(id) ? null : _onePixel;

  @override
  Future<BinResult> moveToBin(List<String> ids) async {
    if (personSaysNo) return BinResult.cancelled;
    final known = <String>{for (final f in _visible) f.item.id};
    final moved = ids.where(known.contains).toList();
    _bin.addAll(moved);
    return _result(ids, moved);
  }

  @override
  Future<BinResult> restoreFromBin(List<String> ids) async {
    if (behavesLikeIPhone) return _result(ids, const <String>[]);
    if (personSaysNo) return BinResult.cancelled;
    final back = ids.where(_bin.contains).toList();
    _bin.removeAll(back);
    return _result(ids, back);
  }

  @override
  Future<BinState> binState() async => BinState(
        count: _bin.length,
        bytes: _bytesOf(_bin),
        canRestoreInApp: !behavesLikeIPhone,
        canEmptyInApp: !behavesLikeIPhone,
      );

  @override
  Future<BinResult> emptyBin() async {
    final ids = _bin.toList();
    if (behavesLikeIPhone) return _result(ids, const <String>[]);
    if (personSaysNo) return BinResult.cancelled;
    final result = _result(ids, ids);
    _gone.addAll(ids);
    _bin.clear();
    return result;
  }

  @override
  Future<void> keep(List<String> ids) async {
    final wanted = ids.toSet();
    _all = <Finding>[
      for (final f in _all)
        wanted.contains(f.item.id) ? f.withGuard(Guard.keptByUser) : f,
    ];
  }

  @override
  Future<void> wipeAppData() async {
    _scanned = 0;
    _stop = false;
  }

  ScanProgress _progress(ScanStage stage) {
    final ticked = _visible.where((f) => f.tickedInAdvance).toList();
    return ScanProgress(
      stage: stage,
      done: _scanned,
      total: _all.length,
      foundCount: ticked.length,
      foundBytes: _sum(ticked),
    );
  }

  BinResult _result(List<String> asked, List<String> changed) {
    final done = changed.toSet();
    return BinResult(
      changedIds: changed,
      failedIds: asked.where((id) => !done.contains(id)).toList(),
      bytes: _bytesOf(done),
    );
  }

  int _bytesOf(Set<String> ids) =>
      _sum(_all.where((f) => ids.contains(f.item.id)));

  static int _sum(Iterable<Finding> items) =>
      items.fold(0, (total, f) => total + f.item.bytes);

  static const List<String> _festivals = <String>[
    'new-year-2027',
    'christmas-2026',
    'diwali-2026',
    'eid-al-fitr-2026',
    'holi-2026',
    'diwali-2025',
  ];

  static List<Finding> _makeFindings(int count, int seed) {
    final random = Random(seed);
    final newest = DateTime(2026, 12, 23, 9);
    return List<Finding>.generate(count, (i) {
      final roll = random.nextInt(100);
      final shelf = switch (roll) {
        < 30 => Shelf.goodMorning,
        < 48 => Shelf.copies,
        < 64 => Shelf.festivals,
        < 72 => Shelf.birthdays,
        < 80 => Shelf.quotes,
        < 89 => Shelf.devotional,
        < 95 => Shelf.notSure,
        _ => Shelf.protected,
      };
      final copy = shelf == Shelf.copies;
      return Finding(
        item: MediaItem(
          id: 'fake-$i',
          source: random.nextInt(10) == 0
              ? MediaSource.telegram
              : MediaSource.whatsapp,
          bytes: 60000 + random.nextInt(540000),
          width: 1080,
          height: 1080 + random.nextInt(5) * 210,
          addedAt: newest.subtract(Duration(minutes: 47 * i)),
        ),
        shelf: shelf,
        confidence: shelf == Shelf.notSure
            ? 40 + random.nextInt(35)
            : 82 + random.nextInt(18),
        reasons: _reasonsFor(shelf),
        guards: shelf == Shelf.protected
            ? <Guard>[Guard.values[random.nextInt(Guard.values.length)]]
            : const <Guard>[],
        copyGroup: copy ? 'group-${i ~/ 12}' : null,
        isBestCopy: copy && random.nextInt(5) == 0,
        festivalKey: shelf == Shelf.festivals
            ? _festivals[random.nextInt(_festivals.length)]
            : null,
      );
    });
  }

  static List<Reason> _reasonsFor(Shelf shelf) => switch (shelf) {
        Shelf.goodMorning => const <Reason>[
            Reason.receivedOnChat,
            Reason.greetingText,
          ],
        Shelf.copies => const <Reason>[
            Reason.receivedOnChat,
            Reason.sameImageAgain,
          ],
        Shelf.festivals => const <Reason>[
            Reason.receivedOnChat,
            Reason.festivalText,
          ],
        Shelf.birthdays => const <Reason>[
            Reason.receivedOnChat,
            Reason.birthdayText,
          ],
        Shelf.quotes => const <Reason>[
            Reason.quoteText,
            Reason.designedCard,
          ],
        Shelf.devotional => const <Reason>[
            Reason.receivedOnChat,
            Reason.devotionalText,
          ],
        Shelf.notSure => const <Reason>[Reason.designedCard],
        Shelf.protected => const <Reason>[],
      };

  /// A valid 1 by 1 grey PNG. The app stretches it to fill a tile.
  static final Uint8List _onePixel = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAIAAACQd1PeAAAADElEQVR4XmPY'
    'c+QUAASKAksqshwUAAAAAElFTkSuQmCC',
  );
}
