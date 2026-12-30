import 'dart:async';
import 'dart:typed_data';

import 'package:contracts/contracts.dart';

import 'store_cards.dart';

/// The drawn gallery in the film. It offers only what the real engine can do
/// today, so the film shows no part that people do not have yet. When the
/// engine learns more, add it here.
///
/// Hardly anything on this phone came twice, so the first shelf to clear is
/// the one with the good mornings.
class FilmGallery
    implements EngineApi, OverviewApi, SpaceApi, VideoApi, LookingApi {
  FilmGallery(StoreCards cards, {required bool behavesLikeIPhone})
    : _all = StoreGallery(
        cards,
        startAccess: PhotoAccess.full,
        behavesLikeIPhone: behavesLikeIPhone,
        count: _images,
        // 20 images every 2 seconds. A real phone took about an hour for
        // 32,000, so this is no faster than the app is.
        tick: const Duration(seconds: 2),
      ),
      _whole = StoreGallery(
        cards,
        startAccess: PhotoAccess.full,
        behavesLikeIPhone: behavesLikeIPhone,
        count: _images,
      ) {
    _whole.lookingAt.listen(_chats.add);
    unawaited(_whole.scan().drain<void>());
    _all.lookingAt.listen(_looking.add);
  }

  static const int _images = 1200;

  final StoreGallery _all;

  /// The same gallery, searched beforehand, because a phone can show an image
  /// before the search has opened it.
  final StoreGallery _whole;

  /// What came through chats. While the phone's list is read, the real engine
  /// names these five times a second.
  final List<String> _chats = <String>[];
  final StreamController<String> _looking = StreamController.broadcast();

  @override
  Stream<String> get lookingAt => _looking.stream;

  @override
  Future<List<ShelfSummary>> shelves() async => <ShelfSummary>[
    for (final s in await _all.shelves())
      if (s.shelf != Shelf.copies) s,
  ];

  @override
  Future<PhotoAccess> access() => _all.access();

  @override
  Future<PhotoAccess> requestAccess() => _all.requestAccess();

  @override
  Future<void> openSystemSettings() => _all.openSystemSettings();

  @override
  Stream<ScanProgress> scan({bool fresh = false}) async* {
    const pages = 12;
    for (var page = 1; page <= pages; page++) {
      yield ScanProgress(
        stage: ScanStage.listing,
        done: 0,
        total: _images * page ~/ pages,
        foundCount: 0,
        foundBytes: 0,
      );
      _looking.add(_chats[page]);
      await Future<void>.delayed(const Duration(milliseconds: 200));
    }
    yield* _all.scan(fresh: fresh);
  }

  @override
  Future<void> cancelScan() => _all.cancelScan();

  @override
  Future<List<FestivalSummary>> festivals() => _all.festivals();

  @override
  Future<List<Finding>> findings(
    Shelf shelf, {
    int offset = 0,
    int limit = 120,
    String? festivalKey,
  }) => _all.findings(
    shelf,
    offset: offset,
    limit: limit,
    festivalKey: festivalKey,
  );

  @override
  Future<Uint8List?> thumbnail(String id, {int size = 256}) =>
      _whole.thumbnail(id, size: size);

  @override
  Future<BinResult> moveToBin(List<String> ids) => _all.moveToBin(ids);

  @override
  Future<BinResult> restoreFromBin(List<String> ids) =>
      _all.restoreFromBin(ids);

  @override
  Future<BinState> binState() => _all.binState();

  @override
  Future<BinResult> emptyBin() => _all.emptyBin();

  @override
  Future<void> keep(List<String> ids) => _all.keep(ids);

  @override
  Future<void> wipeAppData() => _all.wipeAppData();

  @override
  Future<Map<MediaSource, int>> imagesBySource() => _all.imagesBySource();

  @override
  Future<Map<MediaSource, PlaceSummary>> spaceBySource() =>
      _all.spaceBySource();

  @override
  Future<PhotoAccess> videoAccess() => _all.videoAccess();

  @override
  Future<PhotoAccess> requestVideoAccess() => _all.requestVideoAccess();

  @override
  Stream<ScanProgress> scanVideos() => _all.scanVideos();

  @override
  Future<VideoSummary> videoSummary() => _all.videoSummary();

  @override
  Future<List<Finding>> videos({int offset = 0, int limit = 120}) =>
      _all.videos(offset: offset, limit: limit);
}
