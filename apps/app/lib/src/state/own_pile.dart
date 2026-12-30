import 'package:contracts/contracts.dart';

/// The person's own photos that they may not need (B78): several shots of one
/// moment, or the blurred and dark ones.
class OwnPile {
  OwnPile.alike(this._photos) : isAlike = true;
  OwnPile.blurred(this._photos) : isAlike = false;

  final OwnPhotosApi _photos;
  final bool isAlike;

  List<Finding> _found = const <Finding>[];

  /// The sharpest of each moment. It is the one to keep.
  final Set<String> _firsts = <String>{};
  final Set<String> _others = <String>{};

  static const int _everything = 1 << 30;

  /// Shots of one moment stand together, each with the moment's key as its
  /// `copyGroup`.
  Future<List<Finding>> read(int offset, int limit) async {
    // The later pages belong to the same answer as the first.
    if (offset == 0) await _readAll();
    return _found.skip(offset).take(limit).toList();
  }

  Future<void> _readAll() async {
    final firsts = <String>{}, others = <String>{};
    final found = <Finding>[];
    void add(OwnShot shot, {String? moment}) {
      final finding = shot.finding;
      found.add(moment == null ? finding : _inMoment(finding, moment));
      if (shot.goesWithOthers) others.add(finding.item.id);
    }

    if (isAlike) {
      for (final group in await _photos.alikePhotos(limit: _everything)) {
        firsts.add(group.shots.first.finding.item.id);
        for (final shot in group.shots) {
          add(shot, moment: group.key);
        }
      }
    } else {
      for (final shot in await _photos.blurredPhotos(limit: _everything)) {
        add(shot);
      }
    }
    _found = found;
    _firsts
      ..clear()
      ..addAll(firsts);
    _others
      ..clear()
      ..addAll(others);
  }

  static Finding _inMoment(Finding finding, String moment) => Finding(
    item: finding.item,
    shelf: finding.shelf,
    confidence: finding.confidence,
    reasons: finding.reasons,
    guards: finding.guards,
    copyGroup: moment,
  );

  /// Whether one tap for many photos may tick this one too.
  bool goesInOneTap(String id) => _others.contains(id) && !_firsts.contains(id);

  /// These have moved to the bin. Where the sharpest went, the next one is it.
  void forget(Set<String> ids) {
    final without = <String>{
      for (final finding in _found)
        if (_firsts.contains(finding.item.id) && ids.contains(finding.item.id))
          finding.copyGroup!,
    };
    _found = _found.where((f) => !ids.contains(f.item.id)).toList();
    _firsts.removeAll(ids);
    for (final finding in _found) {
      if (without.remove(finding.copyGroup)) _firsts.add(finding.item.id);
    }
  }
}
