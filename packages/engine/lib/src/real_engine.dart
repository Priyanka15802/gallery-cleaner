import 'dart:typed_data';

import 'package:contracts/contracts.dart';
import 'package:meta/meta.dart';

import 'gallery/gallery_reader.dart';
import 'gallery/photo_access.dart';
import 'messages.g.dart';

/// The engine that works on the phone's own gallery.
///
/// A call that has not been built yet throws an [UnimplementedError] naming its
/// task, so it can never be mistaken for an empty gallery or a finished job.
class RealEngine implements EngineApi {
  RealEngine({@visibleForTesting PhoneApi? phone})
    : _phone = phone ?? PhoneApi();

  final PhoneApi _phone;
  late final GalleryReader _gallery = GalleryReader(_phone);

  /// Phone model and system version, for the lab app and `docs/BENCH.md`.
  /// Not part of the contract.
  Future<String> describePhone() async {
    final info = await _phone.deviceInfo();
    return '${info.model}, ${info.systemVersion}';
  }

  /// How many images came from each place, for the lab app. Adds up as it reads.
  /// Not part of the contract.
  Stream<Map<MediaSource, int>> countBySource() async* {
    final counts = <MediaSource, int>{};
    await for (final page in _gallery.pages()) {
      for (final image in page) {
        counts.update(image.item.source, (n) => n + 1, ifAbsent: () => 1);
      }
      yield Map.of(counts);
    }
  }

  @override
  Future<void> openSystemSettings() => _phone.openSystemSettings();

  @override
  Future<PhotoAccess> access() async =>
      photoAccessFrom(await _phone.permissionFacts());

  @override
  Future<PhotoAccess> requestAccess() async =>
      photoAccessFrom(await _phone.requestPermission());

  @override
  Stream<ScanProgress> scan({bool fresh = false}) async* {
    _notBuilt('A8');
  }

  @override
  Future<void> cancelScan() async => _notBuilt('A8');

  @override
  Future<List<ShelfSummary>> shelves() async => _notBuilt('A8');

  @override
  Future<List<FestivalSummary>> festivals() async => _notBuilt('A8');

  @override
  Future<List<Finding>> findings(
    Shelf shelf, {
    int offset = 0,
    int limit = 120,
    String? festivalKey,
  }) async => _notBuilt('A8');

  @override
  Future<Uint8List?> thumbnail(String id, {int size = 256}) async {
    final number = int.tryParse(id);
    return number == null ? null : _phone.thumbnail(number, size);
  }

  @override
  Future<BinResult> moveToBin(List<String> ids) async => _notBuilt('A9');

  @override
  Future<BinResult> restoreFromBin(List<String> ids) async => _notBuilt('A9');

  @override
  Future<BinState> binState() async => _notBuilt('A9');

  @override
  Future<BinResult> emptyBin() async => _notBuilt('A9');

  @override
  Future<void> keep(List<String> ids) async => _notBuilt('A8');

  @override
  Future<void> wipeAppData() async => _notBuilt('A8');

  static Never _notBuilt(String task) =>
      throw UnimplementedError('Not built yet. It arrives with task $task.');
}
