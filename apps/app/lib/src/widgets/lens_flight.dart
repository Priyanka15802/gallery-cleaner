import 'package:flutter/widgets.dart';

/// Where the images stood that fly into the lens on Done, or out of it in the
/// Bin (C42). Review notes them just before it opens Done, and Done takes
/// them once.
abstract final class LensFlight {
  static List<(String, Rect)>? _next;

  /// Done opens without its usual slide, since the images fly to it.
  static bool get waiting => _next != null;

  static void prepare(List<(String, Rect)> places) =>
      _next = places.isEmpty ? null : places;

  static List<(String, Rect)>? take() {
    final next = _next;
    _next = null;
    return next;
  }

  /// Where each of [ids] is drawn on the screen, below [root], in their order.
  /// A tile is found by its `ValueKey<String>`. Ones out of sight are left out.
  static List<(String, Rect)> placesOf(
    BuildContext root,
    Iterable<String> ids, {
    int most = 12,
  }) {
    final wanted = ids.toSet();
    final found = <String, Rect>{};
    final screen = MediaQuery.sizeOf(root);
    void visit(Element element) {
      if (found.length >= most) return;
      final key = element.widget.key;
      if (key is ValueKey<String> &&
          wanted.contains(key.value) &&
          !found.containsKey(key.value)) {
        final box = element.renderObject;
        if (box is RenderBox && box.attached && box.hasSize) {
          final rect = box.localToGlobal(Offset.zero) & box.size;
          if (rect.overlaps(Offset.zero & screen)) found[key.value] = rect;
        }
        return;
      }
      element.visitChildElements(visit);
    }

    root.visitChildElements(visit);
    return <(String, Rect)>[
      for (final id in ids)
        if (found[id] case final Rect rect) (id, rect),
    ];
  }
}
