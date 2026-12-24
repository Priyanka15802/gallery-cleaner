import 'dart:async';

import 'package:contracts/contracts.dart';
import 'package:flutter/foundation.dart';

/// Runs the scan and keeps the shelves up to date while it works.
class ScanController extends ChangeNotifier {
  ScanController(this._engine);

  final EngineApi _engine;
  final Stopwatch _sinceRefresh = Stopwatch();
  StreamSubscription<ScanProgress>? _running;
  bool _disposed = false;

  ScanProgress? _progress;
  ScanProgress? get progress => _progress;

  List<ShelfSummary> _shelves = const <ShelfSummary>[];
  List<ShelfSummary> get shelves => _shelves;

  bool get isRunning => _running != null;

  int get pickedCount => _shelves.fold(0, (sum, s) => sum + s.tickedCount);
  int get pickedBytes => _shelves.fold(0, (sum, s) => sum + s.tickedBytes);

  /// Starts, or continues a scan that was stopped.
  void start() {
    if (isRunning) return;
    _sinceRefresh.start();
    _running = _engine.scan().listen(
      _onProgress,
      onError: (Object _) => _onProgress(
        ScanProgress(
          stage: ScanStage.failed,
          done: _progress?.done ?? 0,
          total: _progress?.total ?? 0,
          foundCount: _progress?.foundCount ?? 0,
          foundBytes: _progress?.foundBytes ?? 0,
        ),
      ),
      onDone: () {
        _running = null;
        unawaited(refresh());
      },
    );
    _notify();
  }

  Future<void> stop() => _engine.cancelScan();

  Future<void> refresh() async {
    _sinceRefresh.reset();
    final shelves = await _engine.shelves();
    if (_disposed) return;
    _shelves = shelves;
    _notify();
  }

  void _onProgress(ScanProgress value) {
    _progress = value;
    _notify();
    // Often enough to see shelves grow, seldom enough to stay smooth.
    if (_sinceRefresh.elapsedMilliseconds > 300) unawaited(refresh());
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    if (isRunning) unawaited(_engine.cancelScan());
    unawaited(_running?.cancel());
    super.dispose();
  }
}
