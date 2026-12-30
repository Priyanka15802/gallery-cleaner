import 'dart:isolate';

import 'package:contracts/contracts.dart';

import '../guards/safety_facts.dart';
import '../guards/safety_messages.g.dart';
import '../rules/decision_rules.dart';
import '../rules/normalise.dart';
import '../scan/patience.dart';
import '../scan/second_reading.dart';
import '../scan/staged_scan.dart' show ImageSource, OpenedImage;
import 'photo_inside.dart';

/// Which still picture of a video is meant, written behind the video's id. The
/// phone's side takes it apart again: `ImageOpener.kt`, `VideoLibrary.swift`.
///
/// [place] runs from 0 to 1 through the video. Null is the preview that the
/// phone keeps, for which the video itself need not be opened.
String stillOf(String id, double? place) => '$id#still=${place ?? 'preview'}';

/// Says whether a video looks like a greeting, from a few still pictures.
///
/// Each still is read by the same readers and judged by the same rules as an
/// image. All of them must look like a drawn card without people, and at least
/// one must be an image that the rules would tick. Whatever would hold a tick
/// on an image, on any of them, holds the video too.
///
/// A yes only gives the video a reason. It never ticks one: a video can show
/// something else between two stills.
final class VideoLook {
  const VideoLook(this.stills, this.rules, this.patience, {this.onAnswer});

  final ImageSource stills;
  final DecisionRules rules;
  final Patience patience;

  /// Hears why a video is no greeting. Only Engine Lab asks, and it looks at
  /// drawn videos.
  final void Function(String why)? onAnswer;

  /// Nearly every video that is no greeting is out after the first of them that
  /// shows more than a card.
  static const List<double> firstPlaces = <double>[0.1, 0.5, 0.9];

  /// Only for a video that would be a greeting after those.
  static const List<double> morePlaces = <double>[0.02, 0.25, 0.4, 0.65, 0.97];

  /// The phone's preview is small and pressed hard. Drawn cards came out at 0.62
  /// to 0.84 there, and real photos below 0.53. It is only the first sieve: its
  /// words are hard to read, and the other stills are judged by them.
  static const double _smoothPreview = 0.5;

  /// A still without any words must be as plain as this, such as the black at a
  /// beginning. Everything else without words may be somebody's own video.
  static const double _plain = 0.97;

  /// So much of a still's words must stand in a wish on another still, when the
  /// still is no wish by itself.
  static const double _shareOfWish = 0.6;

  static const Map<Shelf, Reason> _reasons = <Shelf, Reason>{
    Shelf.goodMorning: Reason.greetingText,
    Shelf.festivals: Reason.festivalText,
    Shelf.birthdays: Reason.birthdayText,
    Shelf.quotes: Reason.quoteText,
  };

  /// The kind of greeting. [VideoSeen.greeting] is null when it is none, and
  /// the whole answer is null when the video could not be opened, or nobody
  /// answered.
  Future<VideoSeen?> lookAt(MediaItem video) async {
    if (await _open(video, null) case final preview?) {
      if (preview.safety.look.flatShare < _smoothPreview ||
          preview.safety.hasPeople) {
        return _isNone('the preview');
      }
    }
    final cards = <_Still>[];
    for (final place in firstPlaces) {
      final still = await _open(video, place);
      if (still == null) return null;
      if (!still.isCard) return _isNone('$place is no card');
      cards.add(still);
    }
    for (final card in cards) {
      if (!await _read(card)) return null;
      // Reading takes the most time, and one of these settles it.
      if (_isHeld(video, card)) return _isNone('held: ${card.text}');
    }
    if (_greeting(video, cards, areLookedAt: false) == null) {
      return const VideoSeen(null);
    }

    // Now it matters. The careful look finds people that the quick one misses.
    for (final card in cards) {
      if (!await _lookCloser(card)) return null;
      if (!card.isCard) return _isNone('somebody at ${card.id}');
    }
    for (final place in morePlaces) {
      final still = await _open(video, place);
      if (still == null) return null;
      if (!still.isCard) return _isNone('$place is no card');
      if (!await _read(still) || !await _lookCloser(still)) return null;
      if (!still.isCard) return _isNone('somebody at $place');
      cards.add(still);
      if (_greeting(video, cards, areLookedAt: true) == null) {
        return const VideoSeen(null);
      }
    }
    return VideoSeen(_greeting(video, cards, areLookedAt: true));
  }

  VideoSeen _isNone(String why) {
    onAnswer?.call(why);
    return const VideoSeen(null);
  }

  /// Null when it could not be opened.
  Future<_Still?> _open(MediaItem video, double? place) async {
    final id = stillOf(video.id, place);
    final opened = await patience.wait(stills.open(id), Patience.toOpen);
    if (opened == null) return null;
    final (safety, hasPhoto) = await _measure(opened);
    return _Still(id, opened.text, safety, hasPhoto: hasPhoto);
  }

  /// False when the words could not be read.
  Future<bool> _read(_Still still) async {
    if (still.text != null) return true;
    final words = await patience.wait(stills.words(still.id), Patience.toOpen);
    if (words == null) return false;
    still.text = words.text;
    if (words.seesUnread) still.safety = still.safety.withUnreadWriting();
    return true;
  }

  Future<bool> _lookCloser(_Still still) async {
    final look = await patience.wait(
      stills.lookCloser(still.id),
      Patience.toLookCloser,
    );
    if (look == null) return false;
    still.safety = still.safety.after(look);
    return true;
  }

  /// Whether something on it would hold a tick, before the careful look.
  bool _isHeld(MediaItem video, _Still still) => SecondReading(rules).holds(
    ImageFacts(
      item: video,
      text: still.text,
      safety: still.safety,
    ).afterLooks(),
  );

  /// Null when [cards] are not those of a greeting. Before the careful look,
  /// it answers as if that found nobody.
  Reason? _greeting(
    MediaItem video,
    List<_Still> cards, {
    required bool areLookedAt,
  }) {
    ImageFacts facts(_Still still, String text) {
      final facts = ImageFacts(item: video, text: text, safety: still.safety);
      return areLookedAt ? facts : facts.afterLooks();
    }

    final reading = SecondReading(rules);
    Finding? best;
    _Still? card;
    // The last one mostly has all the words, when they come one by one.
    for (final still in cards.reversed) {
      final own = facts(still, still.text!);
      if (still.safety.hasPeople || reading.holds(own)) {
        return _no('held: ${still.text}');
      }
      final found = rules.decide(own);
      if (best == null && (found?.tickedInAdvance ?? false)) {
        best = found;
        card = still;
      }
    }
    final reason = _reasons[best?.shelf];
    if (reason == null || card == null) {
      return _no('no wish: ${[for (final still in cards) still.text]}');
    }

    final wishes = <String>[], others = <String>[];
    for (final still in cards) {
      final text = still.text!;
      if (text.trim().isEmpty) {
        if (still.safety.look.flatShare < _plain) return _no('no words');
        continue;
      }
      final isWish = rules.decide(facts(still, text))?.tickedInAdvance ?? false;
      (isWish ? wishes : others).add(text);
    }
    // Half a wish, or one that was read badly, is ticked by nobody. A news
    // report or an invitation behind a wish says something else.
    if (others.any((text) => !wishes.any((wish) => _isMostlyIn(text, wish)))) {
      return _no('something else: $others');
    }
    // A name on one still and a wish on another.
    final all = _joined(wishes + others);
    if (reading.holds(facts(card, all))) return _no('held together: $all');
    return reason;
  }

  Reason? _no(String why) {
    onAnswer?.call(why);
    return null;
  }

  static bool _isMostlyIn(String text, String wish) {
    final words = wordsIn(text).toSet();
    final known = words.intersection(wordsIn(wish).toSet());
    return known.length >= words.length * _shareOfWish;
  }

  /// Without the lines that stand on several stills.
  static String _joined(List<String> texts) {
    final seen = <String>{};
    return <String>[
      for (final text in texts)
        for (final line in text.split('\n'))
          if (seen.add(wordsIn(line).join(' '))) line,
    ].join('\n');
  }
}

/// The answer about one video.
final class VideoSeen {
  const VideoSeen(this.greeting);

  /// Null when it does not look like a greeting.
  final Reason? greeting;
}

final class _Still {
  _Still(this.id, this.text, this.safety, {required this.hasPhoto});

  final String id;

  /// Null until it was read.
  String? text;
  SafetyFacts safety;

  /// A photo stands on it.
  final bool hasPhoto;

  bool get isCard => safety.look.isSmooth && !hasPhoto && !safety.hasPeople;
}

/// Away from the screen's own thread.
Future<(SafetyFacts, bool)> _measure(OpenedImage opened) {
  final SafetyRow row = opened.row;
  final hasUnread = opened.hasUnreadWords;
  final seesUnread = opened.seesUnreadWriting;
  return Isolate.run(() {
    final facts = SafetyFacts.fromPhone(row, keptByPerson: false);
    return (
      SafetyFacts(
        guards: facts.guards,
        hasCameraDetails: facts.hasCameraDetails,
        faces: facts.faces,
        look: facts.look,
        hasUnreadWords: hasUnread,
        seesUnreadWriting: seesUnread,
      ),
      hasPhotoInside(
        row.previewRgba,
        width: row.previewWidth,
        height: row.previewHeight,
      ),
    );
  });
}
