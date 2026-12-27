import 'dart:typed_data';

import 'package:contracts/contracts.dart';

import 'store_cards.dart';

/// The drawn gallery in the film. It offers only what the real engine can do
/// today, so the film shows no part that people do not have yet. When the
/// engine learns more, add it here.
///
/// Hardly anything on this phone came twice, so the first shelf to clear is
/// the one with the good mornings.
class FilmGallery implements EngineApi, OverviewApi, SpaceApi, VideoApi {
  FilmGallery(StoreCards cards, {required bool behavesLikeIPhone})
    : _all = StoreGallery(
        cards,
        startAccess: PhotoAccess.full,
        behavesLikeIPhone: behavesLikeIPhone,
        count: 1200,
        // 20 images every 2 seconds. A real phone took about an hour for
        // 32,000, so this is no faster than the app is.
        tick: const Duration(seconds: 2),
      );

  final StoreGallery _all;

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
  Stream<ScanProgress> scan({bool fresh = false}) => _all.scan(fresh: fresh);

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
      _all.thumbnail(id, size: size);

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
