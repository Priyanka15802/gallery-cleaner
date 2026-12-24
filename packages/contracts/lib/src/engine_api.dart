import 'dart:typed_data';

import 'models.dart';

/// What the engine can do. Track A implements it, Track B calls it.
abstract interface class EngineApi {
  Future<PhotoAccess> access();

  /// Shows the system's question if it still can, then returns the answer.
  Future<PhotoAccess> requestAccess();

  Future<void> openSystemSettings();

  /// Continues an unfinished scan unless [fresh] is true. Results can be read
  /// with [shelves] and [findings] while the scan is still running.
  Stream<ScanProgress> scan({bool fresh = false});

  Future<void> cancelScan();

  /// Shelves with at least one item, largest first.
  Future<List<ShelfSummary>> shelves();

  Future<List<FestivalSummary>> festivals();

  /// Newest first. [festivalKey] narrows the festivals shelf.
  Future<List<Finding>> findings(
    Shelf shelf, {
    int offset = 0,
    int limit = 120,
    String? festivalKey,
  });

  /// JPEG or PNG bytes, or null when the item no longer exists.
  Future<Uint8List?> thumbnail(String id, {int size = 256});

  /// The phone shows its own confirmation box.
  Future<BinResult> moveToBin(List<String> ids);

  /// Android only. Check [BinState.canRestoreInApp] first.
  Future<BinResult> restoreFromBin(List<String> ids);

  Future<BinState> binState();

  /// Deletes for good and frees the space. Android only. Check
  /// [BinState.canEmptyInApp] first.
  Future<BinResult> emptyBin();

  /// The person wants these kept. Never suggest them again.
  Future<void> keep(List<String> ids);

  /// Erases everything this app has stored. Touches no photo.
  Future<void> wipeAppData();
}
