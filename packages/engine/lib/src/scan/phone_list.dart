import 'dart:async';

import '../gallery/gallery_reader.dart';
import 'scan_times.dart';

/// The phone's list of images, asked for ahead of whoever saves it: saving can
/// have to wait for our notes, and the person should see at once that something
/// happens.
final class PhoneList {
  /// Tells [onPage] of every page as soon as the phone has said it. Asks no more
  /// once [over] has completed.
  PhoneList(
    Stream<List<GalleryImage>> pages, {
    required this.times,
    required this.over,
    required this.onPage,
  }) {
    unawaited(over.then((_) => _isOver = true));
    unawaited(_ask(pages));
  }

  final ScanTimes times;
  final Future<void> over;
  final void Function(List<GalleryImage> page) onPage;

  /// The first part is so large, unless the list is slow: which images are
  /// opened first is chosen from it.
  static const int _enough = 500;

  /// Longer than this the first part does not wait for more.
  static const Duration _longestWait = Duration(milliseconds: 400);

  final List<GalleryImage> _waiting = <GalleryImage>[];
  bool _isOver = false;
  bool _isComplete = false;
  bool _isFirst = true;
  (Object, StackTrace)? _problem;
  Completer<void> _change = Completer<void>();

  void _tell() {
    if (!_change.isCompleted) _change.complete();
  }

  Future<void> _ask(Stream<List<GalleryImage>> pages) async {
    final phone = StreamIterator(pages);
    try {
      while (!_isOver && await times.measure(ScanPart.ask, phone.moveNext)) {
        if (_isOver) break;
        _waiting.addAll(phone.current);
        onPage(phone.current);
        _tell();
      }
    } catch (error, stack) {
      _problem = (error, stack);
    } finally {
      _isComplete = true;
      _tell();
    }
    await phone.cancel();
  }

  /// The next images to save. Empty when there are no more, or when the search
  /// is over. Throws what the phone threw, after the images before that.
  Future<List<GalleryImage>> next() async {
    while (_waiting.isEmpty && !_isComplete && !_isOver) {
      await _untilChange();
    }
    if (_isFirst) {
      _isFirst = false;
      final late = Future<void>.delayed(_longestWait);
      var isLate = false;
      unawaited(late.then((_) => isLate = true));
      while (_waiting.length < _enough && !_isComplete && !_isOver && !isLate) {
        await _untilChange(or: late);
      }
    }
    if (_isOver) return const <GalleryImage>[];
    if (_waiting.isEmpty) {
      if (_problem case (final error, final stack)?) {
        Error.throwWithStackTrace(error, stack);
      }
    }
    final part = _waiting.take(_enough).toList();
    _waiting.removeRange(0, part.length);
    return part;
  }

  Future<void> _untilChange({Future<void>? or}) async {
    if (_change.isCompleted) _change = Completer<void>();
    await Future.any(<Future<void>>[_change.future, over, ?or]);
  }
}
