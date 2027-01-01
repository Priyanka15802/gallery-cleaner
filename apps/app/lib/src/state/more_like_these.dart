import 'package:contracts/contracts.dart';
import 'package:flutter/foundation.dart';

import 'review_controller.dart';
import 'scan_controller.dart';

/// How many images on Take a look may be of the same kind as those on a shelf
/// (B83). Whoever has cleared "New Year 2027" and still sees such cards in the
/// gallery learns here where they are.
class MoreLikeThese extends ChangeNotifier {
  MoreLikeThese._(this._engine, this._scan, this.look, this._least)
    : _stage = _scan.progress?.stage {
    _scan
      ..addListener(_onSearch)
      ..lookedCarefully.addListener(read);
  }

  /// Null for a shelf whose kind has no group of its own on Take a look.
  static MoreLikeThese? of(
    Shelf? shelf,
    EngineApi engine,
    ScanController scan,
  ) => switch (shelf) {
    // As few as have a heading there.
    Shelf.festivals => MoreLikeThese._(
      engine,
      scan,
      LookGroup.wishes,
      ReviewController.leastInGroup,
    ),
    Shelf.goodMorning => MoreLikeThese._(
      engine,
      scan,
      LookGroup.greetings,
      _enough,
    ),
    Shelf.quotes => MoreLikeThese._(engine, scan, LookGroup.sayings, _enough),
    _ => null,
  };

  static const int _enough = 10;

  /// More than a phone holds, and still less than makes the engine ask the
  /// phone about each image, as it does before a move.
  static const int _all = 100000;

  final EngineApi _engine;
  final ScanController _scan;

  /// The group on Take a look.
  final LookGroup look;
  final int _least;

  ScanStage? _stage;
  Future<void>? _reading;
  bool _again = false;
  bool _disposed = false;

  int _count = 0;

  /// The number over the group there. 0 when there are too few for a line.
  int get count => _count;

  void _onSearch() {
    final stage = _scan.progress?.stage;
    if (stage == _stage) return;
    _stage = stage;
    read();
  }

  /// Counts again. One count at a time, and once more when something changed
  /// meanwhile.
  Future<void> read() {
    _again = true;
    return _reading ??= _read().whenComplete(() => _reading = null);
  }

  Future<void> _read() async {
    while (_again && !_disposed) {
      _again = false;
      var found = 0;
      try {
        for (final finding in await _engine.findings(
          Shelf.notSure,
          limit: _all,
        )) {
          if (ReviewController.lookOf(finding) == look) found++;
        }
      } on Exception {
        // Then there is no line.
        found = 0;
      }
      if (_disposed) return;
      if (found < _least) found = 0;
      if (found == _count) continue;
      _count = found;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _scan
      ..removeListener(_onSearch)
      ..lookedCarefully.removeListener(read);
    super.dispose();
  }
}
