import 'package:app/src/pretend_gallery.dart';
import 'package:contracts/contracts.dart';

/// A pretend phone whose videos have an answer of their own, as on Android
/// 13 and later. It counts how often the app asked about them.
class VideoPhone extends PretendGallery {
  VideoPhone({
    this.videoState = PhotoAccess.notAsked,
    this.videoAnswer = PhotoAccess.full,
    super.count = 300,
    super.startAccess = PhotoAccess.full,
    super.answer,
  }) : super(tick: Duration.zero);

  /// The phone's answer about videos so far.
  PhotoAccess videoState;

  /// What the person picks when the phone asks about videos.
  final PhotoAccess videoAnswer;

  /// How often the phone's question for videos was shown.
  int asked = 0;

  /// This phone is about videos. Done shows no own photo.
  @override
  Future<MediaItem?> ownPhoto(
    DateTime day, {
    Set<String> without = const <String>{},
  }) async => null;

  @override
  Future<PhotoAccess> videoAccess() async => videoState;

  @override
  Future<PhotoAccess> requestVideoAccess() async {
    if (videoState == PhotoAccess.notAsked) {
      asked++;
      videoState = videoAnswer;
      // So that the pretend engine lets the app look through them.
      await super.requestVideoAccess();
    }
    return videoState;
  }
}
