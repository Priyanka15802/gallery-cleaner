import 'dart:typed_data';

import 'package:contracts/contracts.dart';
import 'package:meta/meta.dart';

import 'messages.g.dart';

/// The engine that works on the phone's own gallery.
///
/// A call that has not been built yet throws an [UnimplementedError] naming its
/// task, so it can never be mistaken for an empty gallery or a finished job.
class RealEngine implements EngineApi {
  RealEngine({@visibleForTesting PhoneApi? phone})
    : _phone = phone ?? PhoneApi();

  final PhoneApi _phone;

  /// Phone model and system version, for the lab app and `docs/BENCH.md`.
  /// Not part of the contract.
  Future<String> describePhone() async {
    final info = await _phone.deviceInfo();
    return '${info.model}, ${info.systemVersion}';
  }

  @override
  Future<void> openSystemSettings() => _phone.openSystemSettings();

  @override
  Future<PhotoAccess> access() async => _notBuilt('A2');

  @override
  Future<PhotoAccess> requestAccess() async => _notBuilt('A2');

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
  Future<Uint8List?> thumbnail(String id, {int size = 256}) async =>
      _notBuilt('A2');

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
