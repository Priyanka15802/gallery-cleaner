import 'package:contracts/contracts.dart';

import '../guards/safety_facts.dart';
import '../rules/decision_rules.dart';
import '../rules/why_not.dart';

/// C43: reads the words of an image again, in other ways, for the few images
/// that the first reading could not decide. On the 1,500 drawn images of C37
/// the readers lost about half of what the rules would find on the true words
/// (`docs/input/cards_result.md`), most of it on gold, curved and outlined
/// letters and on English on Android. Which ways each phone uses was measured
/// first (`docs/input/cards_trial.md`).
abstract interface class ReadsAgain {
  /// Each reading in another way. Null for an image that is gone or cannot be
  /// read in that way.
  List<Future<AgainWords?> Function()> readingsOf(String id);
}

/// The words of one more reading, and whether writing was seen that it could
/// not read. [hasUnread] as `SafetyFacts.hasUnreadWords`.
typedef AgainWords = ({String text, bool seesUnread, bool hasUnread});

/// When a second reading is asked for, and what it may change.
///
/// A second reading may tick an image only by the same rules as the first, and
/// whatever holds a tick in any reading, or in all their words together, holds
/// it: a paper, a word of faith, a name, a message, a face, the person's own
/// choice, a joke, everyday paper words.
final class SecondReading {
  const SecondReading(this.rules);

  final DecisionRules rules;

  /// What holds a tick, whichever reading saw it.
  static const Set<WhyNot> holding = <WhyNot>{
    WhyNot.face,
    WhyNot.paper,
    WhyNot.camera,
    WhyNot.chosen,
    WhyNot.faith,
    WhyNot.message,
    WhyNot.name,
    WhyNot.joke,
    WhyNot.paperWords,
  };

  /// What can be told without the image's place and the rules: a smooth
  /// picture with nobody on it, not from a camera, that shows writing. The
  /// scan asks the store about the rest only then.
  static bool mayBeWanted(SafetyFacts safety, String? text) =>
      text != null &&
      safety.look.isSmooth &&
      !safety.hasPeople &&
      safety.hasCameraDetails != true &&
      (text.trim().isNotEmpty ||
          safety.seesUnreadWriting ||
          safety.hasUnreadWords);

  /// Only for an image that came through a chat, looks like a drawn card with
  /// nobody on it, shows writing, and is neither ticked nor held after the
  /// first reading and the careful look for people. Never for a photo from a
  /// camera.
  bool isWanted(ImageFacts first) {
    final safety = first.safety;
    if (safety == null ||
        !_fromChat(first.item.source) ||
        !safety.look.isSmooth ||
        safety.hasPeople ||
        safety.hasCameraDetails == true ||
        first.looksKept ||
        first.wasBroughtBack) {
      return false;
    }
    final showsWriting =
        (first.text ?? '').trim().isNotEmpty ||
        safety.seesUnreadWriting ||
        safety.hasUnreadWords;
    if (!showsWriting) return false;
    final looked = first.afterLooks();
    return !_ticks(looked) && !holds(looked);
  }

  /// The reading of [again] that gives the image its tick, or null when the
  /// first reading stands: none of them is ticked, or something holds it.
  ///
  /// The scan asks for it before the careful look for people, and the rules
  /// tick nothing before that look. So a reading counts as ticked when it would
  /// be ticked after a look that finds nobody, as in [isWanted]; the look still
  /// comes afterwards and decides on the words chosen here (C46, finding 4 in
  /// `docs/input/safety4.md`). What holds a tick holds it before the look and
  /// after.
  ImageFacts? choose(ImageFacts first, List<ImageFacts> again) {
    // C44: on Android the reader's "writing it could not read" holds no tick,
    // because it stumbles over fancy letters. A second reading of a card in
    // two scripts can then read the greeting and lose the rest: a Gujarati
    // "જય માતાજી" beside "સુપ્રભાત" came out as broken letters and
    // "सुप्रभात", and was ticked. So a second reading ticks only when it read
    // all the writing it saw.
    final ticked = again
        .where((facts) => _ticks(facts.afterLooks()) && !_sawUnread(facts))
        .firstOrNull;
    if (ticked == null) return null;
    return holdingOf(<ImageFacts>[first, ...again]) == null ? ticked : null;
  }

  /// The first of [readings], or all their words together, that holds a tick.
  /// Null when nothing does.
  ImageFacts? holdingOf(List<ImageFacts> readings) => <ImageFacts>[
    ...readings,
    _together(readings),
  ].where((facts) => holds(facts) || holds(facts.afterLooks())).firstOrNull;

  /// What the rules say of [facts], whose words a second reading found, when
  /// [readings] are all the readings of that image, the first one first. The
  /// others only ever hold a tick, or show that it is a paper or about faith.
  /// They never give one. So better rules can still find in them what today's
  /// did not (C46, finding 3 in `docs/input/safety4.md`). [by] is the reading
  /// that decided.
  ({Finding? finding, ImageFacts by}) judge(
    ImageFacts facts,
    List<AgainWords> readings,
  ) {
    final own = (finding: rules.decide(facts), by: facts);
    if (readings.isEmpty) return own;
    final others = <ImageFacts>[
      for (final words in readings) withWords(facts, words),
    ];
    final all = <({Finding? finding, ImageFacts by})>[
      own,
      for (final other in <ImageFacts>[...others, _together(others)])
        (finding: rules.decide(other), by: other),
    ];
    // Before anything else, because no word of a paper may stay saved.
    final paper = all.where((one) => isPaper(one.finding)).firstOrNull;
    if (paper != null) return paper;
    final finding = own.finding;
    if (finding == null || !finding.tickedInAdvance) return own;
    for (final one in all) {
      final shelf = one.finding?.shelf;
      if (shelf == Shelf.protected || shelf == Shelf.devotional) return one;
    }
    final holding = holdingOf(others);
    if (holding == null) return own;
    return (
      finding: Finding(
        item: finding.item,
        shelf: finding.shelf,
        confidence: Finding.tickFrom - 5,
        reasons: finding.reasons,
        guards: finding.guards,
        copyGroup: finding.copyGroup,
        isBestCopy: finding.isBestCopy,
        festivalKey: finding.festivalKey,
      ),
      by: holding,
    );
  }

  static bool isPaper(Finding? finding) =>
      finding?.guards.any(DecisionRules.papers.contains) ?? false;

  /// The words of all [readings], with what the first one could not read.
  static ImageFacts _together(List<ImageFacts> readings) {
    final first = readings.first;
    return ImageFacts(
      item: first.item,
      text: <String>[for (final facts in readings) facts.text ?? ''].join('\n'),
      designed: first.designed,
      repeat: first.repeat,
      safety: first.safety,
      looksKept: first.looksKept,
      wasBroughtBack: first.wasBroughtBack,
    );
  }

  /// [facts] with the words of a second reading, and with what that reading
  /// could not read.
  static ImageFacts withWords(ImageFacts facts, AgainWords words) {
    final safety = facts.safety;
    return ImageFacts(
      item: facts.item,
      text: words.text,
      designed: facts.designed,
      repeat: facts.repeat,
      safety: safety == null ? null : withUnread(safety, words),
      looksKept: facts.looksKept,
      wasBroughtBack: facts.wasBroughtBack,
    );
  }

  /// [safety] with what [words] could not read, instead of what the first
  /// reading could not read.
  static SafetyFacts withUnread(SafetyFacts safety, AgainWords words) =>
      SafetyFacts(
        guards: safety.guards,
        hasCameraDetails: safety.hasCameraDetails,
        faces: safety.faces,
        look: safety.look,
        hasUnreadWords: words.hasUnread,
        seesUnreadWriting: words.seesUnread,
        showsPerson: safety.showsPerson,
        lookedTwice: safety.lookedTwice,
        looksDesignedAround: safety.looksDesignedAround,
      );

  /// Whether something in this reading holds a tick.
  bool holds(ImageFacts facts) {
    final found = rules.decide(facts);
    if (found != null &&
        (found.shelf == Shelf.protected || found.shelf == Shelf.devotional)) {
      return true;
    }
    final why = rules.explain(facts);
    return why.kinds.contains(WordKind.faith) ||
        (!why.isTicked && why.reasons.any(holding.contains));
  }

  static bool _sawUnread(ImageFacts facts) =>
      (facts.safety?.seesUnreadWriting ?? false) ||
      (facts.safety?.hasUnreadWords ?? false);

  bool _ticks(ImageFacts facts) =>
      rules.decide(facts)?.tickedInAdvance ?? false;

  static bool _fromChat(MediaSource source) => switch (source) {
    MediaSource.whatsapp ||
    MediaSource.whatsappBusiness ||
    MediaSource.telegram => true,
    _ => false,
  };
}
