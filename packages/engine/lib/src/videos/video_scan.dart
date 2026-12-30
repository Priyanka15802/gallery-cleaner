import 'package:contracts/contracts.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../gallery/gallery_reader.dart';
import '../gallery/photo_access.dart';
import '../scan/pace.dart';
import '../scan/patience.dart';
import '../scan/without_values.dart';
import 'phone_videos.dart';
import 'video_findings.dart';
import 'video_look.dart';
import 'video_store.dart';

/// Lists the videos, then compares the ones of equal size, then looks at a few
/// still pictures of those that came through a chat.
///
/// Comparing reads whole files, and looking takes seconds, so each answer is
/// saved at once and is not asked for again until the file changes.
final class VideoScan {
  VideoScan(
    this.phone,
    this.patience, {
    this.look,
    this.pace,
    this.mustWait = _never,
    this.wait = const Duration(seconds: 2),
  });

  final PhoneVideos phone;
  final Patience patience;

  /// Null where nobody looks at what a video shows.
  final Future<VideoLook> Function()? look;

  /// Spares a phone that is warm or nearly empty.
  final PaceKeeper? pace;

  /// While this is true no video is opened, because a search for images is at
  /// work and must not become slower.
  final bool Function() mustWait;
  static bool _never() => false;

  /// How often [mustWait] is asked.
  final Duration wait;

  bool _stopped = false;

  /// Ends the run after the video that is being read now, or a few seconds
  /// later when that one is long.
  void stop() {
    _stopped = true;
    patience.stop();
    pace?.stop();
  }

  Stream<ScanProgress> run(Future<VideoStore> Function() open) async* {
    try {
      final store = await open();
      yield _progress(ScanStage.listing);
      final listed = <GalleryImage>[];
      if (!_stopped) {
        await for (final page in phone.pages()) {
          if (_stopped) break;
          listed.addAll(page);
          yield _progress(ScanStage.listing, total: listed.length);
        }
      }
      if (!_stopped) await store.saveListing(listed);

      final unread = _toCompare(await store.all());
      for (var i = 0; i < unread.length && !_stopped; i++) {
        yield await _state(store, ScanStage.copies, unread.length - i);
        if (_stopped) break;
        final video = unread[i].item;
        final key = await _contentKey(video);
        if (key != null && !_stopped) {
          await store.saveContentKey(video.id, key);
        }
      }
      if (look case final look? when !_stopped) {
        await for (final now in _lookForGreetings(store, look)) {
          yield now;
        }
      }
      yield _stopped
          ? await _state(
              store,
              ScanStage.cancelled,
              _toCompare(await store.all()).length,
            )
          : await _state(store, ScanStage.done, 0);
    } catch (error, stack) {
      // Erasing the app's data closes the store under a run that was stopped.
      if (!_stopped) {
        FlutterError.reportError(
          FlutterErrorDetails(
            exception: withoutValues(error),
            stack: stack,
            library: 'engine',
            context: ErrorDescription('while scanning the videos'),
          ),
        );
      }
      yield _progress(_stopped ? ScanStage.cancelled : ScanStage.failed);
    } finally {
      _stopped = true;
    }
  }

  /// The list and its copies are known from the first answer on.
  Stream<ScanProgress> _lookForGreetings(
    VideoStore store,
    Future<VideoLook> Function() open,
  ) async* {
    var unseen = _unseen(await store.all());
    if (unseen.isEmpty) return;
    final tried = <String>{};
    VideoLook? looks;
    while (!_stopped && unseen.isNotEmpty) {
      yield await _state(store, ScanStage.reading, unseen.length);
      if (_stopped) return;
      if (mustWait()) {
        await Future<void>.delayed(wait);
        continue;
      }
      final now = await pace?.now() ?? Pace.full;
      if (now.isRest) {
        await pace!.pause();
        continue;
      }
      final video = unseen.first.item;
      tried.add(video.id);
      final work = Stopwatch()..start();
      await _lookAt(store, looks ??= await open(), video);
      if (now == Pace.gentle) await pace!.pause(work.elapsed);
      // One look can settle several copies.
      unseen = _unseen(await store.all())
          .where((video) => !tried.contains(video.item.id))
          .toList();
    }
  }

  Future<void> _lookAt(
    VideoStore store,
    VideoLook look,
    MediaItem video,
  ) async {
    await store.startLook(video.id);
    try {
      final seen = await look.lookAt(video);
      if (seen != null) {
        await store.saveLook(video.id, seen.greeting);
      } else if (_stopped) {
        await store.giveBackLook(video.id);
      }
    } on NoAnswer {
      if (_stopped) await store.giveBackLook(video.id);
    } on PlatformException catch (error) {
      if (error.code == 'channel-error' || !canReadWith(await phone.access())) {
        await store.giveBackLook(video.id);
        rethrow;
      }
    }
  }

  /// The largest first, because they matter most.
  static List<VideoFacts> _unseen(List<VideoFacts> videos) =>
      videos.where((video) => video.mayBeSeen && !video.wasSeen).toList()
        ..sort((a, b) {
          final bytes = b.item.bytes.compareTo(a.item.bytes);
          return bytes != 0 ? bytes : a.item.id.compareTo(b.item.id);
        });

  /// Null when the file could not be read. The others go on without it, and the
  /// next run asks again.
  Future<String?> _contentKey(MediaItem video) async {
    try {
      return await patience.wait(
        phone.contentKey(video.id),
        Patience.toCompare(video.bytes),
      );
    } on NoAnswer {
      return null;
    } on PlatformException catch (error) {
      if (error.code == 'channel-error' || !canReadWith(await phone.access())) {
        rethrow;
      }
      return null;
    }
  }

  /// Videos that share their size with another one and have no content key yet,
  /// the largest first. Equal sizes follow each other, so copies show early.
  static List<VideoFacts> _toCompare(List<VideoFacts> videos) {
    final bySize = <int, List<VideoFacts>>{};
    for (final video in videos) {
      // The phone reports 0 when it does not know the size.
      if (video.isFromCamera || video.item.bytes <= 0) continue;
      bySize.putIfAbsent(video.item.bytes, () => <VideoFacts>[]).add(video);
    }
    final sizes = bySize.keys.toList()..sort((a, b) => b.compareTo(a));
    return <VideoFacts>[
      for (final size in sizes)
        if (bySize[size]!.length > 1)
          for (final video in bySize[size]!)
            if (video.contentKey == null) video,
    ];
  }

  static Future<ScanProgress> _state(
    VideoStore store,
    ScanStage stage,
    int left,
  ) async {
    final found = videoFindings(await store.all());
    final ticked = found.where((f) => f.tickedInAdvance);
    return ScanProgress(
      stage: stage,
      done: found.length - left,
      total: found.length,
      foundCount: ticked.length,
      foundBytes: ticked.fold(0, (sum, f) => sum + f.item.bytes),
    );
  }

  static ScanProgress _progress(ScanStage stage, {int total = 0}) =>
      ScanProgress(
        stage: stage,
        done: 0,
        total: total,
        foundCount: 0,
        foundBytes: 0,
      );
}
