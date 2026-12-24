import 'package:contracts/contracts.dart';
import 'package:flutter/foundation.dart';

/// The items of one shelf and which of them are ticked.
class ReviewController extends ChangeNotifier {
  ReviewController(this._engine, this.shelf);

  static const int _page = 500;

  final EngineApi _engine;
  final Shelf shelf;
  final Map<String, Finding> _items = <String, Finding>{};
  final Set<String> _ticked = <String>{};
  bool _disposed = false;

  List<Finding> _list = const <Finding>[];
  List<Finding> get items => _list;

  bool _loading = true;
  bool get isLoading => _loading;

  bool get canPick => shelf != Shelf.protected;

  bool isTicked(String id) => _ticked.contains(id);
  int get tickedCount => _ticked.length;
  List<String> get tickedIds => List<String>.unmodifiable(_ticked);
  int get tickedBytes =>
      _ticked.fold(0, (sum, id) => sum + _items[id]!.item.bytes);

  Future<void> load() async {
    var offset = 0;
    while (true) {
      final page = await _engine.findings(shelf, offset: offset, limit: _page);
      if (_disposed) return;
      for (final finding in page) {
        final id = finding.item.id;
        if (_items.containsKey(id)) continue;
        _items[id] = finding;
        // The contract holds the only rule for ticking in advance.
        if (finding.tickedInAdvance) _ticked.add(id);
      }
      _list = _items.values.toList(growable: false);
      _loading = page.length == _page;
      notifyListeners();
      if (!_loading) return;
      offset += _page;
    }
  }

  void toggle(String id) {
    if (!canPick || !_items.containsKey(id)) return;
    if (!_ticked.remove(id)) _ticked.add(id);
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
