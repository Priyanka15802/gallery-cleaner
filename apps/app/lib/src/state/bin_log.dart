/// The ids this app moved to the bin and that are still there. The engine can
/// restore ids but cannot list them, so the app has to remember them.
///
/// In memory only for now, so it is empty after a restart (see DECISIONS_B).
class BinLog {
  final Set<String> _ids = <String>{};

  List<String> get ids => List<String>.unmodifiable(_ids);

  void moved(Iterable<String> ids) => _ids.addAll(ids);

  void left(Iterable<String> ids) => _ids.removeAll(ids.toSet());
}
