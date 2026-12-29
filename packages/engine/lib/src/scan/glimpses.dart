import 'dart:async';

import 'package:contracts/contracts.dart';

import '../gallery/gallery_reader.dart';
import 'reading_order.dart';

/// What `LookingApi` says. Besides the images that a search opens, it names the
/// newest ones from chats from the first page of the phone's list on, one after
/// another. A slow phone needs many seconds before it has opened the first
/// image, but it shows a small preview of one at once.
///
/// Never names a photo that is known to be from the camera.
final class Glimpses {
  Glimpses({this.every = const Duration(milliseconds: 200)});

  final Duration every;

  final StreamController<String> _says = StreamController<String>.broadcast();
  Stream<String> get stream => _says.stream;

  /// The search that these are from.
  Object? _search;
  final List<String> _chats = <String>[];

  /// Named only while no image from a chat is known.
  final List<String> _others = <String>[];
  final Set<String> _said = <String>{};
  Timer? _timer;
  final Stopwatch _sinceLast = Stopwatch();

  /// The search has listed these.
  void add(Object search, List<GalleryImage> page) {
    if (!identical(_search, search)) {
      _forget();
      _search = search;
    }
    for (final MediaItem(:id, :source) in page.map((image) => image.item)) {
      if (ReadingOrder.chats.contains(source)) {
        _chats.add(id);
      } else if (source != MediaSource.camera) {
        _others.add(id);
      }
    }
    if (_timer != null) return;
    _timer = Timer.periodic(every, (_) => _next());
    _next();
  }

  /// The search opens this one now.
  void opens(String id) {
    _said.add(id);
    _sinceLast
      ..reset()
      ..start();
    _says.add(id);
  }

  /// The search is over.
  void end(Object search) {
    if (identical(_search, search)) _forget();
  }

  void _next() {
    // Nobody looks, or the search itself gives enough to see.
    if (!_says.hasListener ||
        _sinceLast.isRunning && _sinceLast.elapsed < every) {
      return;
    }
    final from = _chats.isEmpty ? _others : _chats;
    while (from.isNotEmpty) {
      final id = from.removeAt(0);
      if (!_said.add(id)) continue;
      return _says.add(id);
    }
  }

  void _forget() {
    _timer?.cancel();
    _timer = null;
    _search = null;
    _chats.clear();
    _others.clear();
    _said.clear();
    _sinceLast
      ..stop()
      ..reset();
  }
}
