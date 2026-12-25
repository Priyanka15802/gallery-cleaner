import 'dart:async';

import 'package:contracts/contracts.dart';
import 'package:flutter/foundation.dart';

/// Runs the scan and keeps the shelves up to date while it works.
class ScanController extends ChangeNotifier {
  ScanController(this._engine);

  /// Often enough to see shelves grow, seldom enough to stay smooth.
  static const Duration refreshEvery = Duration(milliseconds: 300);

  final EngineApi _engine;
  StreamSubscription<ScanProgress>? _running;
  Completer<void>? _ended;
  Timer? _untilRefresh;
  bool _missedRefresh = false;
  int _refreshes = 0;
  int _shown = 0;
  bool _again = false;
  bool _disposed = false;

  ScanProgress? _progress;
  ScanProgress? get progress => _progress;

  List<ShelfSummary> _shelves = const <ShelfSummary>[];

  /// While the scan runs, a shelf keeps its place and new ones come after it,
  /// so nothing moves away under a finger. Afterwards the largest is first.
  /// What is kept safe is always last.
  List<ShelfSummary> get shelves => _shelves;

  /// False when there is nothing but what is kept safe.
  bool get hasForwards => _shelves.any((s) => s.shelf != Shelf.protected);

  bool get isRunning => _running != null;

  bool _isStopping = false;

  /// The person pressed Stop and the engine is finishing its last step.
  bool get isStopping => _isStopping;

  int get pickedCount => _shelves.fold(0, (sum, s) => sum + s.tickedCount);
  int get pickedBytes => _shelves.fold(0, (sum, s) => sum + s.tickedBytes);

  /// Starts, or continues a scan that was stopped.
  void start() {
    if (isRunning) return;
    _again = false;
    _isStopping = false;
    _ended = Completer<void>();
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
      onDone: _onDone,
    );
    _notify();
  }

  /// The person shared more photos. Looks again, after the running scan if
  /// there is one, because that one may not know about them.
  void lookAgain() {
    if (isRunning) {
      _again = true;
    } else {
      start();
    }
  }

  Future<void> stop() async {
    if (!isRunning || _isStopping) return;
    _again = false;
    _isStopping = true;
    _notify();
    await _engine.cancelScan();
  }

  /// Erases what the engine has stored, as if the app had never looked.
  Future<void> erase() async {
    // A scan that still runs would write its results again.
    await stop();
    if (isRunning) await _ended?.future;
    await _engine.wipeAppData();
    if (_disposed) return;
    // Answers from before the erasing no longer count.
    _shown = ++_refreshes;
    _progress = null;
    _shelves = const <ShelfSummary>[];
    _notify();
  }

  Future<void> refresh() async {
    final number = ++_refreshes;
    final found = await _engine.shelves();
    // An older answer never replaces a newer one. A slow answer still counts,
    // or a slow phone would show no shelf until the end.
    if (_disposed || number < _shown) return;
    _shown = number;
    _shelves = _inOrder(found);
    _notify();
  }

  List<ShelfSummary> _inOrder(List<ShelfSummary> found) {
    final before = <Shelf>[
      if (isRunning)
        for (final s in _shelves) s.shelf,
    ];
    int place(ShelfSummary s) {
      if (s.shelf == Shelf.protected) return found.length + before.length;
      final old = before.indexOf(s.shelf);
      return old >= 0 ? old : before.length + found.indexOf(s);
    }

    return found.toList()..sort((a, b) => place(a).compareTo(place(b)));
  }

  void _onProgress(ScanProgress value) {
    _progress = value;
    _notify();
    if (_untilRefresh != null) {
      _missedRefresh = true;
      return;
    }
    unawaited(refresh());
    _untilRefresh = Timer(refreshEvery, () {
      _untilRefresh = null;
      if (!_missedRefresh) return;
      _missedRefresh = false;
      unawaited(refresh());
    });
  }

  void _onDone() {
    _running = null;
    _isStopping = false;
    _ended?.complete();
    _untilRefresh?.cancel();
    _untilRefresh = null;
    _missedRefresh = false;
    if (_again) {
      start();
    } else {
      // Also when the shelves cannot be read, or everyone who listens would go
      // on thinking that the search still runs.
      unawaited(refresh().whenComplete(_notify));
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _untilRefresh?.cancel();
    // Not cancelScan, which is the person's Stop. Without a listener the engine
    // stops as well, and the phone may finish the search while it charges.
    unawaited(_running?.cancel());
    super.dispose();
  }
}
