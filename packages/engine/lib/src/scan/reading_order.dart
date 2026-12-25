import 'package:contracts/contracts.dart';

import '../gallery/media_source.dart';
import '../rules/rule_book.dart';

/// What the list says about an image that has not been opened yet.
typedef ListedImage = ({
  String id,
  String name,
  MediaSource source,
  DateTime addedAt,
});

/// Decides which images a search opens first: those that most likely are
/// forwards. It only orders them, and what an image is never depends on it.
final class ReadingOrder {
  ReadingOrder(this.festivals, {required this.crowdedMinutes});

  final List<Festival> festivals;

  /// The minutes, as [minuteOf] counts them, in which so many images were added
  /// that they were copied to the phone rather than received.
  final Set<int> crowdedMinutes;

  /// From this many images in one minute on, it is crowded.
  static const int crowd = 20;

  static const Set<MediaSource> chats = <MediaSource>{
    MediaSource.whatsapp,
    MediaSource.whatsappBusiness,
    MediaSource.telegram,
  };

  static int minuteOf(DateTime time) =>
      time.millisecondsSinceEpoch ~/ Duration.millisecondsPerMinute;

  final Map<DateTime, bool> _isFestival = <DateTime, bool>{};

  /// Chat images from a morning or a festival day, then the other chat images,
  /// then the rest, the newest first in each.
  List<String> sort(Iterable<ListedImage> images) {
    final places = <({String id, int turn, DateTime at})>[
      for (final image in images) _placeOf(image),
    ];
    places.sort((a, b) {
      if (a.turn != b.turn) return a.turn.compareTo(b.turn);
      final newest = b.at.compareTo(a.at);
      return newest != 0 ? newest : b.id.compareTo(a.id);
    });
    return <String>[for (final place in places) place.id];
  }

  ({String id, int turn, DateTime at}) _placeOf(ListedImage image) {
    final addedAt = image.addedAt.toLocal();
    final named = dayInName(image.name);
    // After a move to a new phone, the time is that of the move. The name still
    // says the right day, and when both agree, the time is right too.
    final isTimeKnown = named == null
        ? !crowdedMinutes.contains(minuteOf(addedAt))
        : named == _dayOf(addedAt);
    final at = isTimeKnown ? addedAt : named ?? addedAt;
    final isLikely =
        (isTimeKnown && addedAt.hour >= 5 && addedAt.hour < 10) ||
        ((isTimeKnown || named != null) && _isOnFestival(_dayOf(at)));
    return (
      id: image.id,
      turn: !chats.contains(image.source)
          ? 2
          : isLikely
          ? 0
          : 1,
      at: at,
    );
  }

  bool _isOnFestival(DateTime day) => _isFestival.putIfAbsent(
    day,
    () => festivals.any((festival) => festival.near(day)?.distance == 0),
  );

  static DateTime _dayOf(DateTime time) =>
      DateTime(time.year, time.month, time.day);
}
