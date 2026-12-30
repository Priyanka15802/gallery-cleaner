import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'behind_api.dart';
import 'careful_look_api.dart';
import 'engine_api.dart';
import 'looking_api.dart';
import 'memory_api.dart';
import 'models.dart';
import 'news_api.dart';
import 'overview_api.dart';
import 'own_photos_api.dart';
import 'poster_api.dart';
import 'screenshot_api.dart';
import 'space_api.dart';
import 'video_api.dart';
import 'year_api.dart';

/// A pretend phone gallery. Same seed, same photos, every time.
///
/// Track B builds every screen on this, so it never waits for the real engine.
class FakeEngine
    implements
        EngineApi,
        OverviewApi,
        SpaceApi,
        VideoApi,
        ScreenshotApi,
        PosterApi,
        NewsApi,
        YearApi,
        MemoryApi,
        BehindApi,
        LookingApi,
        CarefulLookApi,
        OwnPhotosApi {
  FakeEngine({
    int count = 1200,
    int videoCount = 60,
    int screenshotCount = 90,
    int posterCount = 45,
    int newsCount = 70,
    int alikeGroupCount = 24,
    int blurredCount = 30,
    int seed = 7,
    PhotoAccess startAccess = PhotoAccess.notAsked,
    this.answer = PhotoAccess.full,
    this.behavesLikeIPhone = false,
    this.personSaysNo = false,
    this.tick = const Duration(milliseconds: 30),
  })  : _access = startAccess,
        _videoAccess = startAccess,
        _all = _makeFindings(count, seed),
        _allVideos = _makeVideos(videoCount, seed),
        _allScreenshots = _makeScreenshots(screenshotCount, seed),
        _allPosters = _makePosters(posterCount, seed),
        _allNews = _makeNews(newsCount, seed),
        _allAlike = _makeAlike(alikeGroupCount, seed),
        _allBlurred = _makeBlurred(blurredCount, seed);

  /// What the person picks when the system asks for photo access.
  final PhotoAccess answer;

  /// iPhone apps cannot restore from the bin or empty it.
  final bool behavesLikeIPhone;

  /// Set to true to act out "Cancel" in the phone's own confirmation box.
  bool personSaysNo;

  /// Set this during a scan to act out a phone that is hot or nearly empty, and
  /// to null to let the scan go on.
  ScanRest? rest;

  /// Whether this phone lets a search go on behind other apps.
  bool behind = true;

  /// The words that [nameSearchBehind] was given last.
  ({String channelName, String title, String stop})? behindWords;

  /// Pause between progress updates. Use [Duration.zero] in tests.
  final Duration tick;

  PhotoAccess _access;
  PhotoAccess _videoAccess;
  List<Finding> _all;
  List<Finding> _allVideos;
  List<Finding> _allScreenshots;
  List<Finding> _allPosters;
  List<Finding> _allNews;

  /// The shots of one moment have the same `copyGroup`, the sharpest first.
  List<Finding> _allAlike;
  List<Finding> _allBlurred;
  int _ownSeen = 0;
  final Set<String> _passed = <String>{};
  int _scanned = 0;
  bool _listed = false;
  bool _videosScanned = false;
  bool _stop = false;
  final Set<String> _bin = <String>{};
  final Set<String> _gone = <String>{};

  bool get _canRead => _allows(_access);

  static bool _allows(PhotoAccess access) =>
      access == PhotoAccess.full || access == PhotoAccess.selectedOnly;

  /// Found so far and still in the gallery.
  Iterable<Finding> get _visible => _all.take(_scanned).where(_isInGallery);

  Iterable<Finding> get _visibleVideos =>
      _allVideos.where((f) => _videosScanned && _isInGallery(f));

  Iterable<Finding> get _visibleScreenshots =>
      _allScreenshots.where((f) => _scanned >= _all.length && _isInGallery(f));

  Iterable<Finding> get _visiblePosters =>
      _allPosters.where((f) => _scanned >= _all.length && _isInGallery(f));

  Iterable<Finding> get _visibleNews =>
      _allNews.where((f) => _scanned >= _all.length && _isInGallery(f));

  /// Seen so far, the groups first.
  Iterable<Finding> get _visibleOwn => _allAlike
      .followedBy(_allBlurred)
      .take(_ownSeen)
      .where((f) => _isInGallery(f) && !f.guards.contains(Guard.keptByUser));

  bool _isInGallery(Finding f) =>
      !_bin.contains(f.item.id) && !_gone.contains(f.item.id);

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
  Future<bool> goesOnBehind() async => behind;

  @override
  Future<void> nameSearchBehind({
    required String channelName,
    required String title,
    required String stop,
  }) async {
    behindWords = (channelName: channelName, title: title, stop: stop);
  }

  final StreamController<String> _opening = StreamController.broadcast();

  @override
  Stream<String> get lookingAt => _opening.stream;

  @override
  Stream<ScanProgress> scan({bool fresh = false}) async* {
    if (!_canRead) {
      yield _progress(ScanStage.failed);
      return;
    }
    _stop = false;
    if (fresh) _scanned = 0;
    _listed = true;
    yield _progress(ScanStage.listing);
    final step = max(1, _all.length ~/ 60);
    while (_scanned < _all.length) {
      await Future<void>.delayed(tick);
      if (_stop) {
        yield _progress(ScanStage.cancelled);
        return;
      }
      final before = _scanned;
      if (rest == null) _scanned = min(_all.length, _scanned + step);
      for (final Finding(:item) in _all.getRange(before, _scanned)) {
        if (item.source != MediaSource.camera) _opening.add(item.id);
      }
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
  Future<Map<MediaSource, int>> imagesBySource() async {
    final counts = <MediaSource, int>{};
    if (!_listed) return counts;
    for (final f in _all.where(_isInGallery)) {
      counts.update(f.item.source, (n) => n + 1, ifAbsent: () => 1);
    }
    return counts;
  }

  @override
  Future<Map<MediaSource, PlaceSummary>> spaceBySource() async {
    final places = <MediaSource, List<Finding>>{};
    if (!_listed) return const <MediaSource, PlaceSummary>{};
    for (final f in _all.where(_isInGallery)) {
      places.putIfAbsent(f.item.source, () => <Finding>[]).add(f);
    }
    return <MediaSource, PlaceSummary>{
      for (final entry in places.entries)
        entry.key: PlaceSummary(
          count: entry.value.length,
          bytes: _sum(entry.value),
        ),
    };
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

  /// Ten images with each [tick]. Nobody is found on any of them, but those with
  /// a confidence of 40 or less, or of 50, do not get this look: they may be
  /// for the person, or show somebody.
  @override
  Stream<CarefulLook> lookCarefully() async* {
    List<String> waiting() => <String>[
          for (final f in _visible)
            if (f.shelf == Shelf.notSure &&
                f.confidence > 40 &&
                f.confidence != 50 &&
                !_passed.contains(f.item.id))
              f.item.id,
        ];
    while (true) {
      final left = waiting();
      yield CarefulLook(passed: Set.of(_passed), waiting: left.length);
      if (left.isEmpty) return;
      await Future<void>.delayed(tick);
      _passed.addAll(left.take(10));
    }
  }

  @override
  Future<PhotoAccess> videoAccess() async => _videoAccess;

  @override
  Future<PhotoAccess> requestVideoAccess() async {
    if (_videoAccess == PhotoAccess.notAsked) _videoAccess = answer;
    return _videoAccess;
  }

  @override
  Stream<ScanProgress> scanVideos() async* {
    if (!_allows(_videoAccess)) {
      yield _videoProgress(ScanStage.failed);
      return;
    }
    _stop = false;
    yield _videoProgress(ScanStage.listing);
    await Future<void>.delayed(tick);
    if (!_stop) {
      _videosScanned = true;
      yield _videoProgress(ScanStage.copies);
      await Future<void>.delayed(tick);
    }
    yield _videoProgress(_stop ? ScanStage.cancelled : ScanStage.done);
  }

  @override
  Future<VideoSummary> videoSummary() async {
    final all = _visibleVideos.toList();
    final ticked = all.where((f) => f.tickedInAdvance).toList();
    return VideoSummary(
      count: all.length,
      bytes: _sum(all),
      tickedCount: ticked.length,
      tickedBytes: _sum(ticked),
    );
  }

  @override
  Future<List<Finding>> videos({int offset = 0, int limit = 120}) async {
    final all = _visibleVideos.toList()
      ..sort((a, b) => b.item.bytes.compareTo(a.item.bytes));
    return all.skip(offset).take(limit).toList();
  }

  @override
  Future<ScreenshotSummary> screenshotSummary() async {
    final offered = _visibleScreenshots.where((f) => f.guards.isEmpty).toList();
    return ScreenshotSummary(
      count: offered.length,
      bytes: _sum(offered),
      keptSafeCount: _visibleScreenshots.length - offered.length,
    );
  }

  @override
  Future<List<Finding>> screenshots({int offset = 0, int limit = 120}) async {
    final all = _visibleScreenshots.where((f) => f.guards.isEmpty).toList()
      ..sort((a, b) => a.item.addedAt.compareTo(b.item.addedAt));
    return all.skip(offset).take(limit).toList();
  }

  @override
  Future<PosterSummary> posterSummary() async {
    final offered = _visiblePosters.where((f) => f.guards.isEmpty).toList();
    return PosterSummary(count: offered.length, bytes: _sum(offered));
  }

  @override
  Future<List<Finding>> posters({int offset = 0, int limit = 120}) async {
    final all = _visiblePosters.where((f) => f.guards.isEmpty).toList()
      ..sort((a, b) => a.item.addedAt.compareTo(b.item.addedAt));
    return all.skip(offset).take(limit).toList();
  }

  @override
  Future<NewsSummary> newsSummary() async {
    final offered = _visibleNews.where((f) => f.guards.isEmpty).toList();
    return NewsSummary(count: offered.length, bytes: _sum(offered));
  }

  @override
  Future<List<Finding>> news({int offset = 0, int limit = 120}) async {
    final all = _visibleNews.where((f) => f.guards.isEmpty).toList()
      ..sort((a, b) => a.item.addedAt.compareTo(b.item.addedAt));
    return all.skip(offset).take(limit).toList();
  }

  @override
  Stream<OwnPhotosLook> lookAtOwnPhotos() async* {
    final total = _allAlike.length + _allBlurred.length;
    if (!_canRead || _scanned < _all.length) return;
    yield OwnPhotosLook(done: _ownSeen, total: total);
    while (_ownSeen < total) {
      await Future<void>.delayed(tick);
      _ownSeen = min(total, _ownSeen + 6);
      yield OwnPhotosLook(done: _ownSeen, total: total);
    }
  }

  List<AlikeGroup> get _alikeGroups {
    final groups = <String, List<Finding>>{};
    for (final f in _visibleOwn.where((f) => f.copyGroup != null)) {
      groups.putIfAbsent(f.copyGroup!, () => <Finding>[]).add(f);
    }
    return <AlikeGroup>[
      for (final MapEntry(:key, :value) in groups.entries)
        if (value.length > 1)
          AlikeGroup(key: key, shots: value.map(_shot).toList()),
    ];
  }

  static OwnShot _shot(Finding f) => OwnShot(
        finding: f,
        goesWithOthers: f.guards.every((g) => g == Guard.takenWithCamera),
      );

  @override
  Future<AlikeSummary> alikeSummary() async {
    final groups = _alikeGroups;
    final spare = <Finding>[
      for (final group in groups)
        for (final shot in group.shots.skip(1)) shot.finding,
    ];
    return AlikeSummary(
      groups: groups.length,
      count: spare.length,
      bytes: _sum(spare),
    );
  }

  @override
  Future<List<AlikeGroup>> alikePhotos({
    int offset = 0,
    int limit = 60,
  }) async =>
      _alikeGroups.skip(offset).take(limit).toList();

  @override
  Future<BlurredSummary> blurredSummary() async {
    final all = _visibleOwn.where((f) => f.copyGroup == null).toList();
    return BlurredSummary(count: all.length, bytes: _sum(all));
  }

  @override
  Future<List<OwnShot>> blurredPhotos({int offset = 0, int limit = 120}) async {
    final all = _visibleOwn.where((f) => f.copyGroup == null).toList()
      ..sort((a, b) => a.item.addedAt.compareTo(b.item.addedAt));
    return all.skip(offset).take(limit).map(_shot).toList();
  }

  @override
  Future<YearInForwards?> year(int year) async {
    if (_scanned < _all.length) return null;
    const kinds = <Shelf>{
      Shelf.goodMorning,
      Shelf.festivals,
      Shelf.birthdays,
      Shelf.quotes,
    };
    final found = _all
        .where((f) => kinds.contains(f.shelf) && f.item.addedAt.year == year)
        .toList();
    if (found.isEmpty) return null;
    final counts = <Shelf, int>{};
    final byMonth = List<int>.filled(12, 0);
    final days = <DateTime, int>{};
    final festivals = <String, int>{};
    for (final f in found) {
      final at = f.item.addedAt;
      byMonth[at.month - 1]++;
      _count(counts, f.shelf);
      _count(days, DateTime(at.year, at.month, at.day));
      final key = f.festivalKey;
      if (key != null) _count(festivals, key);
    }
    final day = _most(days);
    final festival = _most(festivals);
    return YearInForwards(
      year: year,
      counts: counts,
      byMonth: byMonth,
      busiestDay: day?.key,
      busiestDayCount: day?.value ?? 0,
      topFestivalKey: festival?.key,
      topFestivalCount: festival?.value ?? 0,
    );
  }

  static void _count<K>(Map<K, int> counts, K key) =>
      counts.update(key, (n) => n + 1, ifAbsent: () => 1);

  static MapEntry<K, int>? _most<K>(Map<K, int> counts) {
    MapEntry<K, int>? most;
    for (final entry in counts.entries) {
      if (most == null || entry.value > most.value) most = entry;
    }
    return most;
  }

  /// Three own photos: one, two and three years before [day].
  @override
  Future<MediaItem?> ownPhoto(
    DateTime day, {
    Set<String> without = const <String>{},
  }) async {
    if (!_canRead) return null;
    for (var years = 1; years <= 3; years++) {
      final id = 'fake-own-$years';
      if (without.contains(id)) continue;
      return MediaItem(
        id: id,
        source: MediaSource.camera,
        bytes: 3400000,
        width: 4080,
        height: 3072,
        addedAt: DateTime(day.year - years, day.month, day.day, 17, 30),
      );
    }
    return null;
  }

  ScanProgress _videoProgress(ScanStage stage) {
    final all = _visibleVideos.toList();
    final ticked = all.where((f) => f.tickedInAdvance).toList();
    return ScanProgress(
      stage: stage,
      done: stage == ScanStage.done ? all.length : 0,
      total: all.length,
      foundCount: ticked.length,
      foundBytes: _sum(ticked),
    );
  }

  @override
  Future<Uint8List?> thumbnail(String id, {int size = 256}) async =>
      _gone.contains(id) ? null : _onePixel;

  @override
  Future<BinResult> moveToBin(List<String> ids) async {
    if (personSaysNo) return BinResult.cancelled;
    final known = <String>{
      for (final f in _visible
          .followedBy(_visibleVideos)
          .followedBy(_visibleScreenshots)
          .followedBy(_visiblePosters)
          .followedBy(_visibleNews)
          .followedBy(_visibleOwn))
        f.item.id,
    };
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
    List<Finding> guarded(List<Finding> all) => <Finding>[
          for (final f in all)
            wanted.contains(f.item.id) ? f.withGuard(Guard.keptByUser) : f,
        ];
    _all = guarded(_all);
    _allVideos = guarded(_allVideos);
    _allScreenshots = guarded(_allScreenshots);
    _allPosters = guarded(_allPosters);
    _allNews = guarded(_allNews);
    _allAlike = guarded(_allAlike);
    _allBlurred = guarded(_allBlurred);
  }

  @override
  Future<void> wipeAppData() async {
    _scanned = 0;
    _listed = false;
    _videosScanned = false;
    _stop = false;
    _passed.clear();
    _ownSeen = 0;
  }

  ScanProgress _progress(ScanStage stage) {
    final canRest = stage == ScanStage.copies || stage == ScanStage.reading;
    final ticked = _visible.where((f) => f.tickedInAdvance).toList();
    return ScanProgress(
      stage: stage,
      done: _scanned,
      total: _all.length,
      foundCount: ticked.length,
      foundBytes: _sum(ticked),
      rest: canRest ? rest : null,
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

  int _bytesOf(Set<String> ids) => _sum(
        _all
            .followedBy(_allVideos)
            .followedBy(_allScreenshots)
            .followedBy(_allPosters)
            .followedBy(_allNews)
            .followedBy(_allAlike)
            .followedBy(_allBlurred)
            .where((f) => ids.contains(f.item.id)),
      );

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

  /// Every fifth video is on the phone twice, and every ninth is the person's
  /// own.
  static List<Finding> _makeVideos(int count, int seed) {
    final random = Random(seed);
    final newest = DateTime(2026, 12, 23, 9);
    var bytes = 0;
    return List<Finding>.generate(count, (i) {
      final isCopy = i % 5 == 1;
      final isBest = i % 5 == 0 && i + 1 < count;
      if (!isCopy) bytes = 2000000 + random.nextInt(90000000);
      final inGroup = isCopy || isBest;
      final isOwn = !inGroup && i % 9 == 2;
      return Finding(
        item: MediaItem(
          id: 'fake-video-$i',
          source: isOwn ? MediaSource.camera : MediaSource.whatsapp,
          bytes: bytes,
          width: 720,
          height: 1280,
          addedAt: newest.subtract(Duration(hours: 5 * i)),
          isVideo: true,
        ),
        shelf: inGroup
            ? Shelf.copies
            : isOwn
                ? Shelf.protected
                : Shelf.notSure,
        confidence: inGroup || isOwn ? 95 : 40,
        reasons: <Reason>[
          if (!isOwn) Reason.receivedOnChat,
          if (inGroup) Reason.sameImageAgain,
        ],
        guards: isOwn ? const <Guard>[Guard.takenWithCamera] : const <Guard>[],
        copyGroup: inGroup ? 'video-group-${i ~/ 5}' : null,
        isBestCopy: isBest,
      );
    });
  }

  /// The newest one is older than 30 days. Spread over three years, so that
  /// the page has years to show.
  static List<Finding> _makeNews(int count, int seed) {
    final random = Random(seed + 51);
    final newest = DateTime(2026, 11, 20, 8);
    return List<Finding>.generate(
      count,
      (i) => Finding(
        item: MediaItem(
          id: 'fake-news-$i',
          source: MediaSource.whatsapp,
          bytes: 60000 + random.nextInt(300000),
          width: 1080,
          height: 1350,
          addedAt: newest.subtract(Duration(days: 13 * i)),
        ),
        shelf: Shelf.notSure,
        confidence: 0,
      ),
    );
  }

  /// The newest one is older than 30 days.
  static List<Finding> _makePosters(int count, int seed) {
    final random = Random(seed);
    final newest = DateTime(2026, 11, 14, 11);
    return List<Finding>.generate(
      count,
      (i) => Finding(
        item: MediaItem(
          id: 'fake-poster-$i',
          source: MediaSource.whatsapp,
          bytes: 90000 + random.nextInt(400000),
          width: 1080,
          height: 1350,
          addedAt: newest.subtract(Duration(days: 17 * i)),
        ),
        shelf: Shelf.notSure,
        confidence: 0,
      ),
    );
  }

  /// Two to five shots of each moment. In every seventh group one of the others
  /// is a favourite.
  static List<Finding> _makeAlike(int groups, int seed) {
    final random = Random(seed);
    final newest = DateTime(2026, 12, 21, 17);
    return <Finding>[
      for (var g = 0; g < groups; g++)
        for (var i = 0; i < 2 + g % 4; i++)
          _ownPhoto(
            'fake-alike-$g-$i',
            random,
            newest.subtract(Duration(days: 13 * g, seconds: 4 * i)),
            group: 'moment-$g',
            guard: g % 7 == 3 && i == 1 ? Guard.favourite : null,
          ),
    ];
  }

  /// Somebody is on every fifth one.
  static List<Finding> _makeBlurred(int count, int seed) {
    final random = Random(seed);
    final newest = DateTime(2026, 12, 18, 20);
    return List<Finding>.generate(
      count,
      (i) => _ownPhoto(
        'fake-blurred-$i',
        random,
        newest.subtract(Duration(days: 29 * i)),
        guard: i % 5 == 2 ? Guard.faceInPhoto : null,
      ),
    );
  }

  static Finding _ownPhoto(
    String id,
    Random random,
    DateTime addedAt, {
    String? group,
    Guard? guard,
  }) =>
      Finding(
        item: MediaItem(
          id: id,
          source: MediaSource.camera,
          bytes: 2500000 + random.nextInt(3500000),
          width: 4000,
          height: 3000,
          addedAt: addedAt,
        ),
        shelf: Shelf.notSure,
        confidence: 0,
        guards: <Guard>[Guard.takenWithCamera, if (guard != null) guard],
        copyGroup: group,
      );

  /// Every eighth screenshot is a ticket and kept safe.
  static List<Finding> _makeScreenshots(int count, int seed) {
    final random = Random(seed);
    final newest = DateTime(2026, 12, 20, 18);
    return List<Finding>.generate(count, (i) {
      final isTicket = i % 8 == 3;
      return Finding(
        item: MediaItem(
          id: 'fake-screenshot-$i',
          source: MediaSource.screenshot,
          bytes: 150000 + random.nextInt(900000),
          width: 1080,
          height: 2400,
          addedAt: newest.subtract(Duration(days: 9 * i)),
        ),
        shelf: isTicket ? Shelf.protected : Shelf.notSure,
        confidence: isTicket ? 95 : 40,
        guards: isTicket ? const <Guard>[Guard.ticket] : const <Guard>[],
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
        Shelf.quotes => const <Reason>[Reason.quoteText, Reason.designedCard],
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
