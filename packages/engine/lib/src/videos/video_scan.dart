import 'package:contracts/contracts.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../gallery/gallery_reader.dart';
import '../gallery/photo_access.dart';
import '../scan/patience.dart';
import '../scan/without_values.dart';
import 'phone_videos.dart';
import 'video_findings.dart';
import 'video_store.dart';

/// Lists the videos, then compares the ones of equal size.
///
/// Comparing reads whole files, so each answer is saved at once and is not
/// asked for again until the file changes.
final class VideoScan {
  VideoScan(this.phone, this.patience);

  final PhoneVideos phone;
  final Patience patience;
  bool _stopped = false;

  /// Ends the run after the video that is being read now, or a few seconds
  /// later when that one is long.
  void stop() {
    _stopped = true;
    patience.stop();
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
