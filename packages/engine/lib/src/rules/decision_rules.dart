import 'dart:math';

import 'package:contracts/contracts.dart';

import '../guards/image_look.dart';
import '../guards/safety_facts.dart';
import 'normalise.dart';
import 'rule_book.dart';
import 'screenshot_rules.dart';
import 'why_not.dart';

/// What is known about one image when the rules look at it.
final class ImageFacts {
  const ImageFacts({
    required this.item,
    this.text,
    this.designed,
    this.repeat,
    this.safety,
    this.looksKept = false,
    this.wasBroughtBack = false,
  });

  final MediaItem item;

  /// Everything read from the image. Empty when there was nothing to read, null
  /// when nobody has looked yet. Nothing is ticked before the text is known,
  /// because a copy of a bill looks like any other copy.
  final String? text;

  /// 0 for a photo, 1 for a drawn card. Null when it was not measured. Then a
  /// smooth image with words on it is taken for a card, and nothing is taken
  /// for a photo, because many cards have a photo behind the words.
  final double? designed;

  final RepeatFacts? repeat;

  /// Favourites, faces, camera details and layout. Null when nobody has looked
  /// yet. Nothing is ticked before that, because it may be someone's photo.
  final SafetyFacts? safety;

  /// The person kept another image that looks the same as this one.
  final bool looksKept;

  /// The person took this image out of the bin. It stays on its shelf, but
  /// only they may tick it again.
  final bool wasBroughtBack;

  /// The same if every careful look finds nobody.
  ImageFacts afterLooks() => ImageFacts(
    item: item,
    text: text,
    designed: designed,
    repeat: repeat?.afterLookAtBest,
    safety: safety?.after(const CloserLook()),
    looksKept: looksKept,
    wasBroughtBack: wasBroughtBack,
  );
}

/// This image's place in a group of repeats.
final class RepeatFacts {
  const RepeatFacts({
    required this.group,
    this.isBest = false,
    this.sameBytes = false,
    this.bestText,
    this.bestWasLookedAt = false,
  });

  final String group;

  /// The copy we keep.
  final bool isBest;

  /// An exact copy. False for a picture that was resized or compressed again:
  /// that match can be wrong, so it needs the same text as well.
  final bool sameBytes;

  /// The text of the copy we keep, for near copies.
  final String? bestText;

  /// The copy we keep has had its careful look for people too. A smaller copy
  /// can hide people that are plain to see on it.
  final bool bestWasLookedAt;

  /// Whether a tick has to wait for a look at the copy we keep. A file with the
  /// same bytes shows the same, so its own look is enough.
  bool get needsLookAtBest => !isBest && !sameBytes && !bestWasLookedAt;

  RepeatFacts get afterLookAtBest => RepeatFacts(
    group: group,
    isBest: isBest,
    sameBytes: sameBytes,
    bestText: bestText,
    bestWasLookedAt: true,
  );
}

/// Which careful look for people an image needs before it can be ticked, or
/// offered as an old screenshot.
enum LookNeeded { none, own, ofBest }

/// Decides the shelf, the confidence and the reasons for one image.
///
/// The order matters: guards, then notices written for this person, then faith,
/// then forwards, then repeats. Only a clear forward or an exact copy reaches
/// [Finding.tickFrom].
final class DecisionRules {
  const DecisionRules(this.book);

  final RuleBook book;

  /// Null when there is nothing to say about the image. It is then left alone.
  Finding? decide(ImageFacts facts) {
    final finding = _decide(facts);
    if (!facts.looksKept || finding == null || finding.guards.isNotEmpty) {
      return finding;
    }
    // The person chose to keep this picture, so do not ask about it again. Only
    // its other copies may go, also resized ones. The best one stands beside
    // them, never ticked, because the person did not keep that one themselves.
    // Never one that would not be ticked for its own sake.
    if (facts.repeat != null &&
        finding.shelf != Shelf.devotional &&
        finding.shelf != Shelf.notSure) {
      return _repeat(facts);
    }
    return _finding(
      facts,
      Shelf.protected,
      95,
      guards: const <Guard>[Guard.keptByUser],
    );
  }

  /// Whether the words of [facts] are those of a greeting, a festival card or a
  /// quote that is ticked for its own sake, and not as a copy.
  bool isTickedGreeting(ImageFacts facts) =>
      decide(
        ImageFacts(item: facts.item, text: facts.text, safety: facts.safety),
      )?.tickedInAdvance ??
      false;

  /// The look that keeps [facts] from being ticked, or from being offered as an
  /// old screenshot, when nothing else does. Its
  /// own comes first: if that shows people, the other is not needed.
  LookNeeded lookNeeded(ImageFacts facts) {
    final safety = facts.safety;
    if (safety == null) return LookNeeded.none;
    final needsBest = facts.repeat?.needsLookAtBest ?? false;
    if (safety.lookedTwice && !needsBest) return LookNeeded.none;
    final now = decide(facts);
    if (now == null && !safety.lookedTwice && _isIdleScreenshot(facts)) {
      return LookNeeded.own;
    }
    if (now == null || now.confidence < _justNoTick) return LookNeeded.none;
    final then = decide(facts.afterLooks());
    if (!then!.tickedInAdvance) return LookNeeded.none;
    return safety.lookedTwice ? LookNeeded.ofBest : LookNeeded.own;
  }

  /// Whether this may be offered as an old screenshot: it is on no shelf, nobody
  /// is on it, also after the careful look, and it shows nothing that may matter
  /// later. In doubt it is not offered. It is never ticked either way.
  bool isOldScreenshot(ImageFacts facts) =>
      (facts.safety?.lookedTwice ?? false) && _isIdleScreenshot(facts);

  bool _isIdleScreenshot(ImageFacts facts) {
    final text = facts.text;
    final safety = facts.safety;
    if (facts.item.source != MediaSource.screenshot ||
        text == null ||
        safety == null ||
        safety.hasPeople ||
        facts.looksKept) {
      return false;
    }
    return _saysNothingThatMatters(facts) && decide(facts) == null;
  }

  /// What only apps, games and news pages write, and no more. False when
  /// something could not be read.
  bool _saysNothingThatMatters(ImageFacts facts) {
    final text = facts.text;
    final safety = facts.safety;
    if (text == null ||
        safety == null ||
        safety.hasUnreadWords ||
        safety.seesUnreadWriting) {
      return false;
    }
    final day = facts.item.addedAt;
    if (_Reading(book, text, day).holdsPhoneOrMoney) return false;
    final rest = restOfIdleScreenshot(book, text, safety.look);
    return rest != null && !_Reading(book, rest, day).mayBeNeeded;
  }

  /// The look of a photo from the camera does not say that it is a paper. A
  /// plain light one may be a paper in writing that the phone does not know.
  bool looksLikeNoPaper(ImageLook look) =>
      !look.isPage && !look.isPlainAndLight;

  /// The words on a photo from the camera leave no doubt that it is no paper,
  /// notice or message. Many words are always in doubt, and so is a single word
  /// that is on bills. The date that some cameras print on a photo is not.
  bool saysNoPaper(MediaItem item, String text) {
    final said = text.replaceAll(_printedDate, ' ');
    if (wordsIn(said).length > _wordsOnAPhoto) return false;
    final read = _Reading(book, said, item.addedAt);
    return read.guards.isEmpty &&
        !read.isPersonal &&
        !read.mayBeNeeded &&
        !_longNumber.hasMatch(said);
  }

  static const int _wordsOnAPhoto = 8;

  /// "2025/12/24 18:30", "24-12-2025".
  static final RegExp _printedDate = RegExp(
    r'(?<!\d)(?:20\d{2}([-/.: ])\d{1,2}\1\d{1,2}|\d{1,2}([-/.])\d{1,2}\2(?:20)?\d{2})'
    r'(?!\d)(?:[ ,]+\d{1,2}:\d{2}(?::\d{2})?(?: *[ap]m)?)?',
    caseSensitive: false,
  );

  /// Part of a number on a card, a bill or a car.
  static final RegExp _longNumber = RegExp('[0-9०-९]{4}');

  /// Whether [text] has a word of faith of any kind.
  bool speaksOfFaith(String text) =>
      _Reading(book, text, DateTime(2026)).speaksOfFaith;

  Finding? _decide(ImageFacts facts) {
    final text = facts.text ?? '';
    final read = _Reading(book, text, facts.item.addedAt);

    final topic = _topic(read, isPlainCard: _isPlainCardFromChat(facts));

    final safety = facts.safety;
    final guards = _guards(facts, read, topic);
    if (guards.isNotEmpty) {
      return _finding(facts, Shelf.protected, 95, guards: guards.toList());
    }

    final reasons = <Reason>[?topic?.reason];
    final sure = topic == null ? 0 : _confidence(facts, read, topic);
    // On Take a look one tap can tick all sayings, but never one of faith (B81).
    final unsure = <Reason>[
      ...reasons,
      if (topic?.shelf == Shelf.quotes && read.speaksOfFaith)
        Reason.devotionalText,
    ];

    // Perhaps a card with a stock photo or a drawn child, perhaps two friends
    // with a greeting written across. Only the person can tell.
    if ((safety?.hasPeople ?? false) &&
        topic?.shelf != Shelf.devotional &&
        (topic != null || facts.repeat != null)) {
      return _finding(facts, Shelf.notSure, 50, reasons: unsure);
    }
    if (read.isPersonal) {
      if (topic == null && !_looksForwarded(facts)) return _repeat(facts);
      return _finding(facts, Shelf.notSure, 40, reasons: unsure);
    }
    // C53: "Happy New Year 2027, to my Dadi, from Riya" is a child's own
    // drawing for one grandmother, not a forward: it is signed with a name.
    // It waits on Take a look as a message does, out of reach of "Tick all"
    // (40 is `_perhapsPersonal`). Android read "to my Dadi" as "o ny Dad", so
    // the name alone holds it. "Happy Rakhi to my dear brother" signs nothing
    // and stays a forward.
    if (topic?.shelf == Shelf.festivals && read.isSignedByName) {
      return _finding(facts, Shelf.notSure, 40, reasons: unsure);
    }
    if (topic != null && topic.shelf == Shelf.devotional) {
      return _finding(facts, Shelf.devotional, max(sure, 50), reasons: reasons);
    }
    if (topic != null && sure >= Finding.tickFrom) {
      return _finding(
        facts,
        topic.shelf,
        _looksLikePage(facts) ? _justNoTick : sure,
        reasons: reasons,
        festivalKey: topic.festivalKey,
      );
    }
    final repeat = _repeat(facts);
    if (repeat != null) return repeat;
    if (read.isUnlabelledQuote && _looksForwarded(facts)) {
      return _finding(facts, Shelf.quotes, sure, reasons: reasons);
    }
    if (_isSayingOnCard(facts, read)) {
      return _finding(
        facts,
        Shelf.quotes,
        sure.clamp(_worthALook, _justNoTick),
        reasons: const <Reason>[Reason.quoteText],
      );
    }
    // A card for somebody with a name, or with many other words. It belongs
    // with the others, but the person may know them, so it is not ticked. One
    // for the family is theirs to look at.
    if (topic != null &&
        topic.shelf == Shelf.birthdays &&
        !read.isAboutOwnPeople &&
        _looksForwarded(facts)) {
      return _finding(facts, topic.shelf, sure, reasons: reasons);
    }
    if (sure >= _worthALook) {
      return _finding(facts, Shelf.notSure, sure, reasons: unsure);
    }
    if (_looksForwarded(facts) && read.words.length >= 2) {
      return _finding(facts, Shelf.notSure, _worthALook);
    }
    if (_isUnreadCard(facts, read)) {
      return _finding(
        facts,
        Shelf.notSure,
        unreadCard,
        reasons: <Reason>[if (!_isCard(facts)) Reason.designedCard],
      );
    }
    return null;
  }

  /// C45: the confidence of a card from a chat whose writing nobody could
  /// read. Every other image on Take a look has [_worthALook] or more, so the
  /// app can show these last, in a group of their own.
  static const int unreadCard = 30;

  /// C45: a drawn card from a chat with nobody on it, on which writing was
  /// seen, but fewer than two words were read: Gujarati, Bengali, Tamil, Telugu
  /// or Punjabi, or letters that the readers lose. Before, it stood on no
  /// shelf, as if the app had not seen it. Never ticked. A page, a photo from
  /// a camera and anything with a guard stay where they were.
  static bool _isUnreadCard(ImageFacts facts, _Reading read) {
    final safety = facts.safety;
    if (safety == null ||
        !_fromChat(facts.item.source) ||
        safety.hasPeople ||
        safety.hasCameraDetails == true ||
        !safety.look.isSmooth ||
        safety.look.isPage ||
        _isPhoto(facts) ||
        facts.looksKept ||
        facts.wasBroughtBack ||
        read.words.length >= 2) {
      return false;
    }
    // Writing that could not be read, or one word.
    return safety.seesUnreadWriting || read.words.length == 1;
  }

  Set<Guard> _guards(ImageFacts facts, _Reading read, _Topic? topic) {
    final safety = facts.safety;
    // The weather and a cricket score are full of figures, but they are no
    // paper.
    final isOnlyFigures =
        facts.item.source == MediaSource.screenshot &&
        !read.namesAPaper &&
        _saysNothingThatMatters(facts);
    return <Guard>{
      ...?safety?.guards,
      if (facts.item.source == MediaSource.camera ||
          (safety?.hasCameraDetails ?? false))
        Guard.takenWithCamera,
      if (!isOnlyFigures) ...read.guards,
      if (safety != null &&
          safety.faces.isNotEmpty &&
          !_facesAreOnCard(facts, safety, read, topic))
        Guard.faceInPhoto,
      // The words say better what kind of paper it is. A screenshot looks like
      // a page whatever it shows.
      if (safety != null &&
          _looksLikePage(facts) &&
          read.guards.isEmpty &&
          !_isPlainlyCard(facts, read, topic))
        Guard.document,
    };
  }

  /// A screenshot looks like a page whatever it shows.
  static bool _looksLikePage(ImageFacts facts) =>
      facts.item.source != MediaSource.screenshot &&
      (facts.safety?.look.isPage ?? false);

  /// A pale card with small drawings looks like a page with lines of print. The
  /// few words on it say that it is none, when they are a greeting or a saying
  /// and nothing else. It is never ticked, because there may be writing on it
  /// that the phone did not see.
  static bool _isPlainlyCard(ImageFacts facts, _Reading read, _Topic? topic) {
    final safety = facts.safety!;
    if (!_looksForwarded(facts) ||
        safety.hasUnreadWords ||
        safety.seesUnreadWriting ||
        safety.hasPeople ||
        read.words.length > _fewWords ||
        read.isPersonal ||
        read.hasPaperWords ||
        read.hasFigures) {
      return false;
    }
    return _isSayingOnCard(facts, read) ||
        topic != null &&
            topic.clear &&
            topic.shelf != Shelf.devotional &&
            read.knowsNearlyEveryWord;
  }

  static const int _fewWords = 16;

  /// A saying without a heading such as "Suvichar", and nothing beside it.
  static bool _isSayingOnCard(ImageFacts facts, _Reading read) =>
      _looksForwarded(facts) &&
      read.isSaying &&
      !(facts.safety?.hasPeople ?? false) &&
      !(facts.safety?.hasUnreadWords ?? false);

  static const int _worthALook = 40;

  /// The most that an image can get which must not be ticked.
  static const int _justNoTick = Finding.tickFrom - 5;

  /// Whether it came through a chat, such as WhatsApp.
  static bool isFromChat(MediaSource source) => _fromChat(source);

  static bool _fromChat(MediaSource source) => switch (source) {
    MediaSource.whatsapp ||
    MediaSource.whatsappBusiness ||
    MediaSource.telegram => true,
    _ => false,
  };

  static bool _isCard(ImageFacts facts) {
    final designed = facts.designed;
    if (designed != null) return designed >= 0.6;
    final look = facts.safety?.look;
    return look != null &&
        look.isSmooth &&
        (facts.text ?? '').trim().isNotEmpty;
  }

  static bool _isPhoto(ImageFacts facts) => (facts.designed ?? 1) < 0.3;

  static bool _looksForwarded(ImageFacts facts) =>
      _fromChat(facts.item.source) && _isCard(facts);

  /// A god, a leader or a drawn child on a greeting may be no photo of someone
  /// the person knows, so it is not said to be one. It is not ticked either.
  static bool _facesAreOnCard(
    ImageFacts facts,
    SafetyFacts safety,
    _Reading read,
    _Topic? topic,
  ) =>
      (topic != null &&
          (topic.clear || topic.shelf == Shelf.quotes) &&
          !read.isPersonal &&
          !_isPhoto(facts) &&
          !safety.isSafeWithoutWords) ||
      _isPosterOfSomebody(facts, safety, read, topic);

  /// C48: a poster from a chat, with something designed around the people on
  /// it, whose words are a clear greeting, festival or saying, or name faith.
  /// The person may not know who is on it, a shopkeeper, a neighbour or a god,
  /// but only they can tell. So it goes to Take a look, or to Devotional, and
  /// is never ticked (`hasPeople`). A shop's name may stand on it. A birthday
  /// or anniversary, a message, the person's own people or a paper are theirs:
  /// Kept safe.
  static bool _isPosterOfSomebody(
    ImageFacts facts,
    SafetyFacts safety,
    _Reading read,
    _Topic? topic,
  ) {
    if (topic == null ||
        !safety.looksDesignedAround ||
        !_fromChat(facts.item.source) ||
        safety.hasCameraDetails == true ||
        read.isPersonal ||
        read.isAboutOwnPeople ||
        read.guards.isNotEmpty) {
      return false;
    }
    return switch (topic.shelf) {
      Shelf.devotional => true,
      Shelf.goodMorning || Shelf.festivals || Shelf.quotes => topic.clear,
      _ => false,
    };
  }

  /// A card from a chat on which all writing was read.
  static bool _isPlainCardFromChat(ImageFacts facts) =>
      _looksForwarded(facts) &&
      !(facts.safety?.seesUnreadWriting ?? true) &&
      !(facts.safety?.hasUnreadWords ?? true);

  _Topic? _topic(_Reading read, {required bool isPlainCard}) {
    if (read.has(Heading.devotional) || read.namesTheHoly) {
      return const _Topic(Shelf.devotional, Reason.devotionalText);
    }
    final isBirthday = read.has(Heading.birthday);
    final festival = read.festival;
    // "Happy Birthday Rakhi" in August is not a festival card.
    if (festival != null &&
        festival.isNear &&
        read.has(Heading.wish) &&
        !(isBirthday && read.namesSomeoneAtBirthday)) {
      return _Topic(
        Shelf.festivals,
        Reason.festivalText,
        festivalKey: '${festival.slug}-${festival.year}',
      );
    }
    if (isBirthday) {
      return _Topic(
        Shelf.birthdays,
        Reason.birthdayText,
        clear: !read.namesSomeoneAtBirthday,
      );
    }
    if (read.has(Heading.goodMorning) || read.has(Heading.goodNight)) {
      return const _Topic(Shelf.goodMorning, Reason.greetingText);
    }
    // Without a wish, "Lohri 2027" is a card and "Lohri at Sharma house" is not.
    if (festival != null) {
      final clear = festival.isNear && read.isFestivalCard;
      return _Topic(
        Shelf.festivals,
        Reason.festivalText,
        festivalKey: clear ? '${festival.slug}-${festival.year}' : null,
        clear: clear,
      );
    }
    if (read.has(Heading.quote) || read.quotesSomeone) {
      return const _Topic(Shelf.quotes, Reason.quoteText);
    }
    // Anywhere else the same words may be somebody's caption or a shop's
    // sign, so they are judged as before.
    if (isPlainCard && read.isPlainSaying) {
      return const _Topic(Shelf.quotes, Reason.quoteText);
    }
    // No festival is named, but the day says which one "Jai Hind" is for.
    final hinted = read.hintedFestival;
    if (hinted != null && read.isFestivalCard) {
      return _Topic(
        Shelf.festivals,
        Reason.festivalText,
        festivalKey: '${hinted.slug}-${hinted.year}',
      );
    }
    if (read.quoteWords >= 3) {
      return const _Topic(Shelf.quotes, Reason.quoteText, clear: false);
    }
    if (read.has(Heading.god)) {
      return const _Topic(Shelf.devotional, Reason.devotionalText);
    }
    if (read.has(Heading.otherDay) || read.quoteWords == 2) {
      return const _Topic(Shelf.quotes, Reason.quoteText, clear: false);
    }
    return null;
  }

  int _confidence(ImageFacts facts, _Reading read, _Topic topic) {
    // What could not be read may be a prayer, a name or an amount.
    final sure =
        topic.clear &&
        !read.hasBrokenWords &&
        // A saying of faith, labelled as a quote or not (C49).
        !(topic.shelf == Shelf.quotes && read.speaksOfFaith) &&
        !(topic.shelf == Shelf.festivals && read.isJoke) &&
        !(facts.safety?.hasUnreadWords ?? false);
    return _points(facts, read, topic).clamp(0, sure ? 99 : _justNoTick);
  }

  int _points(ImageFacts facts, _Reading read, _Topic topic) {
    var points = topic.clear ? 70 : 45;
    if (_fromChat(facts.item.source)) points += 15;
    if (_isCard(facts)) points += 10;
    if (_isPhoto(facts)) points -= 25;
    if (facts.safety?.hasCameraDetails == false) points += 5;
    return _penalties(
      facts,
      read,
      topic,
    ).values.fold(points, (sum, penalty) => sum - penalty);
  }

  static Map<WhyNot, int> _penalties(
    ImageFacts facts,
    _Reading read,
    _Topic topic,
  ) => <WhyNot, int>{
    if (facts.item.source == MediaSource.screenshot) WhyNot.screenshot: 40,
    if (read.words.length > _longText) WhyNot.tooMany: 25,
    if (read.everydayPaperWords > 0)
      WhyNot.paperWords: 15 * read.everydayPaperWords,
    if (topic.shelf != Shelf.quotes && read.isMostlyUnfamiliar)
      WhyNot.unfamiliar: 35,
  };

  /// What stands between this image and a tick, for the speed run of the lab
  /// app. It decides nothing: [decide] does.
  Explanation explain(ImageFacts facts) {
    final finding = decide(facts);
    final read = _Reading(book, facts.text ?? '', facts.item.addedAt);
    final topic = _topic(read, isPlainCard: _isPlainCardFromChat(facts));
    final kinds = <WordKind>{
      if (read.has(Heading.goodMorning) || read.has(Heading.goodNight))
        WordKind.greeting,
      if (read.festival != null || topic?.shelf == Shelf.festivals)
        WordKind.festival,
      if (read.has(Heading.birthday)) WordKind.birthday,
      if (read.has(Heading.quote) || topic?.shelf == Shelf.quotes)
        WordKind.quote,
      if (topic?.shelf == Shelf.devotional || read.has(Heading.god))
        WordKind.faith,
    };
    final isTicked = finding?.tickedInAdvance ?? false;
    if (topic == null || isTicked) {
      return Explanation(
        wordCount: read.words.length,
        kinds: kinds,
        isTicked: isTicked,
      );
    }

    final safety = facts.safety;
    final guards = _guards(facts, read, topic);
    final isDevotional = topic.shelf == Shelf.devotional;
    final penalties = isDevotional
        ? const <WhyNot, int>{}
        : _penalties(facts, read, topic);
    final points = _points(facts, read, topic);
    final isShort = !isDevotional && points < Finding.tickFrom;
    final withoutPenalties = penalties.values.fold(points, (a, b) => a + b);
    final reasons = <WhyNot>{
      if ((safety?.hasPeople ?? false) || guards.contains(Guard.faceInPhoto))
        WhyNot.face,
      if (guards.any(papers.contains) || _looksLikePage(facts)) WhyNot.paper,
      if (guards.contains(Guard.takenWithCamera)) WhyNot.camera,
      if (guards.contains(Guard.favourite) ||
          guards.contains(Guard.keptByUser) ||
          facts.looksKept ||
          facts.wasBroughtBack)
        WhyNot.chosen,
      if (isDevotional) WhyNot.faith,
      if (read.isPersonal) WhyNot.message,
      if (!topic.clear)
        topic.shelf == Shelf.birthdays ? WhyNot.name : WhyNot.unclear,
      if (topic.shelf == Shelf.festivals && read.isJoke) WhyNot.joke,
      if ((safety?.hasUnreadWords ?? false) || read.hasBrokenWords)
        WhyNot.unread,
      if (isShort) ...penalties.keys,
      if (isShort && topic.clear && withoutPenalties < Finding.tickFrom)
        WhyNot.tooFew,
      if (facts.repeat?.isBest ?? false) WhyNot.staying,
    };
    return Explanation(
      wordCount: read.words.length,
      kinds: kinds,
      isTicked: false,
      reasons: reasons.isEmpty ? const <WhyNot>{WhyNot.secondLook} : reasons,
      missingPoints: isShort ? Finding.tickFrom - points : 0,
    );
  }

  /// Guards that say what kind of paper it is.
  static const Set<Guard> papers = <Guard>{
    Guard.document,
    Guard.bill,
    Guard.ticket,
    Guard.medical,
  };

  /// More words than this is a letter or an article, not a card.
  static const int _longText = 60;

  Finding? _repeat(ImageFacts facts) {
    final repeat = facts.repeat;
    if (repeat == null) return null;
    final bestText = repeat.bestText;
    final text = facts.text;
    // A plain light image without words may be a paper that could not be read.
    final unread =
        (text ?? '').trim().isEmpty &&
        (facts.safety?.look.isPlainAndLight ?? false);
    final certain =
        text != null &&
        !unread &&
        !_looksLikePage(facts) &&
        !(facts.safety?.hasUnreadWords ?? false) &&
        (repeat.sameBytes || (bestText != null && saysTheSame(text, bestText)));
    return _finding(facts, Shelf.copies, repeat.isBest || certain ? 95 : 70);
  }

  Finding _finding(
    ImageFacts facts,
    Shelf shelf,
    int confidence, {
    List<Reason> reasons = const <Reason>[],
    List<Guard> guards = const <Guard>[],
    String? festivalKey,
  }) {
    final repeat = facts.repeat;
    final safety = facts.safety;
    final mayTick =
        safety != null &&
        safety.lookedTwice &&
        !safety.hasPeople &&
        !(repeat?.needsLookAtBest ?? false) &&
        !facts.wasBroughtBack;
    return Finding(
      item: facts.item,
      shelf: shelf,
      confidence: mayTick || guards.isNotEmpty
          ? confidence
          : min(confidence, _justNoTick),
      reasons: <Reason>[
        if (_fromChat(facts.item.source)) Reason.receivedOnChat,
        ...reasons,
        if (repeat != null) Reason.sameImageAgain,
        if (_isCard(facts)) Reason.designedCard,
        if (facts.safety?.hasCameraDetails == false) Reason.noCameraDetails,
      ],
      guards: guards,
      copyGroup: repeat?.group,
      isBestCopy: repeat?.isBest ?? false,
      festivalKey: festivalKey,
    );
  }
}

final class _Topic {
  const _Topic(this.shelf, this.reason, {this.festivalKey, this.clear = true});

  final Shelf shelf;
  final Reason reason;
  final String? festivalKey;

  /// False when the words alone leave doubt. Such an image is never ticked.
  final bool clear;
}

typedef _FestivalSeen = ({String slug, int year, bool isNear});

/// Everything the text of one image says.
final class _Reading {
  _Reading(this._book, this._raw, this._day) : words = _book.read(_raw) {
    _matches = _book.find(words);
    for (final match in _matches) {
      _headings.addAll(match.meaning.headings);
    }
    for (final match in _book.findSafety(words)) {
      for (final heading in match.meaning.headings) {
        final said = words.sublist(match.start, match.end).join(' ');
        if (heading == Heading.paperWord) {
          _paperWords.add(said);
        } else {
          _safety.putIfAbsent(heading, () => <String>{}).add(said);
        }
      }
    }
    festival = _findFestival(_day);
  }

  final RuleBook _book;
  final String _raw;
  final DateTime _day;
  final List<String> words;
  late final List<Match> _matches;
  late final _FestivalSeen? festival;
  final Set<Heading> _headings = <Heading>{};
  final Map<Heading, Set<String>> _safety = <Heading, Set<String>>{};

  final Set<String> _paperWords = <String>{};

  bool has(Heading heading) => _headings.contains(heading);

  int _count(Heading heading) => _safety[heading]?.length ?? 0;

  /// The nearest festival named. On equal terms, the one named first.
  _FestivalSeen? _findFestival(DateTime day) {
    _FestivalSeen? best;
    var bestDistance = 1000;
    for (final match in _matches) {
      for (final festival in match.meaning.festivals) {
        final near = festival.near(day);
        if (near == null) {
          best ??= (slug: festival.slug, year: day.year, isNear: false);
        } else if (near.distance < bestDistance) {
          bestDistance = near.distance;
          best = (slug: festival.slug, year: near.year, isNear: true);
        }
      }
    }
    return best;
  }

  /// The festival that a phrase hints at on this day. The nearest one, and on
  /// equal terms the one hinted at first.
  late final _FestivalSeen? hintedFestival = () {
    _FestivalSeen? best;
    var bestDistance = 1000;
    for (final match in _matches) {
      for (final hint in match.meaning.hints) {
        // "Patang jaisi unchaai aapke jeevan mein rahe" wishes without the
        // word, as a blessing (C38).
        if (!hint.isSaying && !has(Heading.wish) && !has(Heading.blessing)) {
          continue;
        }
        final near = hint.festival.near(_day);
        if (near == null || near.distance >= bestDistance) continue;
        // C53: a New Year card with last year's number ("Cheers to 2026" on
        // 1 January 2027) is forwarded again every year.
        final lastYear =
            hint.festival.slug == 'new-year' && hint.year == near.year - 1;
        if (hint.year != null && hint.year != near.year && !lastYear) continue;
        bestDistance = near.distance;
        best = (slug: hint.festival.slug, year: near.year, isNear: true);
      }
    }
    return best;
  }();

  /// A card that names or hints at a festival, and not somebody's caption such
  /// as "Kolam outside the house for Pongal". The festival stands there like a
  /// title, or the words are those of cards and wish something.
  bool get isFestivalCard {
    if (_safety.isNotEmpty ||
        has(Heading.family) ||
        has(Heading.ownStory) ||
        (has(Heading.name) && words.length < _sentence)) {
      return false;
    }
    if (!has(Heading.wish) && !has(Heading.blessing)) return _isTitle;
    var unknown = 0;
    for (final (i, word) in words.indexed) {
      if (_known[i] || _dayOrYear.hasMatch(word)) continue;
      // Only English spelling shows a name: "crackling", but not "Rohan".
      if (!_inSmallLetters.contains(word)) return false;
      unknown++;
    }
    return unknown * 6 <= words.length;
  }

  bool get _isTitle {
    final titled = List<bool>.filled(words.length, false);
    for (final Match(:start, :end, :meaning) in _matches) {
      if (meaning.festivals.isNotEmpty ||
          meaning.hints.isNotEmpty ||
          meaning.headings.contains(Heading.title)) {
        titled.fillRange(start, end, true);
      }
    }
    return words.indexed.every(
      (w) => titled[w.$1] || _dayOrYear.hasMatch(w.$2),
    );
  }

  late final Set<String> _inSmallLetters = <String>{
    for (final match in _smallWord.allMatches(_raw)) ...wordsIn(match[0]!),
  };
  static final RegExp _smallWord = RegExp(r'(?<![A-Za-z])[a-z]+(?![A-Za-z])');

  /// In fewer words than this, "Khushi" is a girl and not happiness.
  static const int _sentence = 6;

  /// "26", "2027", "78th".
  static final RegExp _dayOrYear = RegExp(
    r'^(?:[0-3]?[0-9]|20[0-9]{2}|(?=.*[0-9])[0-9iosbg]{1,2}(?:st|nd|rd|th))$',
  );

  /// "Me on 2 January: asleep". Greetings do not let people speak in turn.
  bool get isJoke => has(Heading.joke) || _speaker.hasMatch(_raw);

  static final RegExp _speaker = RegExp(
    r'(?:^|[.!?\n]) *(?:me|nobody|no one|everyone|wife|husband|mom|dad|boss|'
    r'teacher|student|friend|doctor)\b[^:.!?\n]{0,25}:',
    caseSensitive: false,
  );

  /// Words that quotes use, and the name of someone who is quoted. Not a road,
  /// a school or a university of that name.
  bool get quotesSomeone =>
      has(Heading.quoteAuthor) && quoteWords > 0 && _safety.isEmpty;

  late final List<Guard> guards = _paperByWords.isEmpty
      ? <Guard>[?_paperByFigures()]
      : _paperByWords;

  /// It says that it is a paper. Without that, only its figures do.
  bool get namesAPaper => _paperByWords.isNotEmpty;

  late final List<Guard> _paperByWords = <Guard>[
    if (_isPaper(Heading.document, Heading.documentMaybe) ||
        _idNumbers.any((p) => p.hasMatch(_raw)))
      Guard.document,
    if (_isPaper(Heading.bill, Heading.billMaybe) ||
        (_money.hasMatch(_raw) && _count(Heading.billMaybe) > 0))
      Guard.bill,
    if (_isPaper(Heading.ticket, Heading.ticketMaybe)) Guard.ticket,
    if (_isPaper(Heading.medical, Heading.medicalMaybe)) Guard.medical,
  ];

  bool _isPaper(Heading sure, Heading maybe) =>
      _count(sure) > 0 || _count(maybe) >= 2;

  /// Many papers name nothing that is only on papers, but they hold figures and
  /// an everyday word or two of any kind: "Tailor, advance 300, 20 June". A
  /// greeting, a quote or a notice with figures is something else.
  Guard? _paperByFigures() {
    if (_isGreeting ||
        has(Heading.wish) ||
        has(Heading.quote) ||
        has(Heading.quoteAuthor) ||
        _count(Heading.notice) > 0 ||
        _count(Heading.memorial) > 0) {
      return null;
    }
    final kinds = <Guard, int>{
      Guard.document: _count(Heading.documentMaybe),
      Guard.bill: _count(Heading.billMaybe),
      Guard.ticket: _count(Heading.ticketMaybe),
      Guard.medical: _count(Heading.medicalMaybe),
    };
    final figures = words.where(_figure.hasMatch).length;
    // Many shops carry the name of a god.
    if (has(Heading.devotional) && figures < 3) return null;
    final said = everydayPaperWords + _paperWords.length;
    final isPaper =
        said >= 2 && figures >= 1 ||
        said >= 1 && figures >= 2 && quoteWords < 2 ||
        figures >= 4 && figures * 4 >= words.length;
    if (!isPaper) return null;
    return kinds.entries.reduce((a, b) => b.value > a.value ? b : a).key;
  }

  static final RegExp _figure = RegExp('[0-9]');

  /// Words that are on papers but also in ordinary sentences.
  int get everydayPaperWords =>
      _count(Heading.documentMaybe) +
      _count(Heading.billMaybe) +
      _count(Heading.ticketMaybe) +
      _count(Heading.medicalMaybe);

  /// Written for this person or their group, or about someone who died.
  bool get isPersonal {
    if (_count(Heading.notice) > 0 || _count(Heading.memorial) > 0) return true;
    if (_clock.hasMatch(_raw) ||
        _phone.hasMatch(_raw) ||
        _money.hasMatch(_raw) ||
        _percent.hasMatch(_raw)) {
      return true;
    }
    if (_isGreeting && _tellsSomething) return true;
    final allowed = _isGreeting || has(Heading.quote) ? 0 : 1;
    return _count(Heading.noticeMaybe) > allowed;
  }

  bool get holdsPhoneOrMoney => _phone.hasMatch(_raw) || _money.hasMatch(_raw);

  /// Any sign of a paper, a notice or a message, for screenshots. The clock and
  /// the battery stand on every one of them and say nothing.
  bool get mayBeNeeded =>
      _safety.isNotEmpty || _paperWords.isNotEmpty || _tellsSomething;

  /// A greeting and then news, a question or an errand, such as "Good morning
  /// beta, your grandfather is better now. Come home soon."
  late final bool _tellsSomething = () {
    if (words.any(_iWill.hasMatch)) return true;
    final hints = <String>{};
    final addressee = _addressee;
    if (addressee != null) {
      hints.add('to somebody');
      // A card for one relative is short and says what cards say.
      final isLong = words.length >= _longerThanAWish;
      if (isLong && _known.indexOf(false, addressee) >= 0) return true;
    }
    int? tellerEnds;
    var toldByYou = false;
    for (final Match(:start, :end, :meaning) in _book.findMessage(words)) {
      final headings = meaning.headings;
      if (headings.contains(Heading.message)) return true;
      if (headings.contains(Heading.messageMaybe)) {
        hints.add(words.sublist(start, end).join(' '));
      }
      if (headings.contains(Heading.teller)) {
        tellerEnds = end;
        toldByYou = words[start] == 'you';
      } else if (headings.contains(Heading.helper) && tellerEnds == start) {
        tellerEnds = end;
      }
      if (tellerEnds == null || tellerEnds >= words.length) continue;
      // "The sweets you sent" can be a card as well.
      if (_isDeed(tellerEnds)) {
        if (!toldByYou) return true;
        hints.add('you did');
      }
      tellerEnds = tellerEnds == end ? end : null;
    }
    return hints.length >= 2;
  }();

  bool _isDeed(int at) =>
      _book
          .findMessage(<String>[words[at]])
          .any((m) => m.meaning.headings.contains(Heading.deed)) ||
      (_doneOrDoing.hasMatch(words[at]) && !_doneOnCards.contains(words[at]));

  /// Where the text after "Good morning beta" or "Good morning Kavya" begins.
  int? get _addressee {
    for (final Match(:end, :meaning) in _matches) {
      final isGreeting =
          meaning.festivals.isNotEmpty ||
          meaning.headings.contains(Heading.goodMorning) ||
          meaning.headings.contains(Heading.goodNight);
      if (!isGreeting) continue;
      var at = end;
      while (at < words.length && _beforeAddressee.contains(words[at])) {
        at++;
      }
      if (at >= words.length) return null;
      for (final m in _book.findMessage(words.sublist(at))) {
        if (m.start > 0) break;
        if (m.meaning.headings.contains(Heading.addressee)) return at + m.end;
      }
      final isName =
          !_known[at] &&
          !isDevanagari(words[at]) &&
          _beforeComma.contains(words[at]);
      if (isName) return at + 1;
    }
    return null;
  }

  /// "Kavya" in "Good morning Kavya, ...", but not "Relations" in "Good
  /// morning. Relations are like birds."
  late final Set<String> _beforeComma = <String>{
    for (final match in _commaWord.allMatches(_raw)) ...wordsIn(match[1]!),
  };
  static final RegExp _commaWord = RegExp('([A-Za-z]{3,}) *,');

  static const Set<String> _beforeAddressee = <String>{
    'dear',
    'my',
    'mr',
    'mrs',
  };
  static const int _longerThanAWish = 8;

  /// "Knitted", "sitting". Cards say "I prayed" and "we are sending" too.
  static final RegExp _doneOrDoing = RegExp(r'^[a-z]{2,}(?:ed|ing)$');
  static final Set<String> _doneOnCards = wordsIn(
    'blessed loved need wished prayed hoped wishing sending praying hoping '
    'loving living being learned learning celebrating bring sing king spring '
    'indeed hundred used',
  ).toSet();

  /// "karunga", "aaungi", "करूंगा": only somebody speaking of themselves.
  static final RegExp _iWill = RegExp(
    '(?:[uo]n+g[ai]|\u0942\u0902\u0917[\u093e\u0940]|\u090a\u0902\u0917[\u093e\u0940])\$',
  );

  bool get _isGreeting =>
      has(Heading.goodMorning) ||
      has(Heading.goodNight) ||
      has(Heading.birthday) ||
      festival != null;

  /// Nothing says "quote", but it is full of the words quotes use. A shop's
  /// slogan and a letter from a parent can be too, so it is never ticked.
  bool get isUnlabelledQuote =>
      !_isGreeting && !has(Heading.quote) && quoteWords >= 3;

  /// The reader broke a word in Devanagari: it begins with a vowel sign or a
  /// virama, or has two vowel signs in a row ("राधेिराथे", "्ूर"). No word is
  /// written like that, so something was misread there, perhaps a word of
  /// faith or "Papa", and nothing is ticked for those words (C38, from C37's
  /// cards on the phones).
  late final bool hasBrokenWords = _broken.hasMatch(_raw);

  static final RegExp _broken = RegExp(
    '(?:^|[^\u0900-\u097F])[\u0900-\u0903\u093A-\u094D]|'
    '[\u093E-\u094C][\u093E-\u094C]|'
    '\u094D[\u093E-\u094D]',
  );

  /// A saying and nothing else, as cards from chats carry them: "Kind words
  /// cost little", "Mehnat karte raho". Words that quotes use carry it, every
  /// word is one we know and none is a name, and nothing in it is about
  /// somebody, for sale, to be done, at a time or in a place. An advert or a
  /// friend's own words have at least one such word, so the lists of
  /// [Heading.noSaying], messages and notices decide (C38).
  late final bool isPlainSaying = () {
    if (words.length < 2 ||
        words.length > _longSaying ||
        _isGreeting ||
        hintedFestival != null ||
        has(Heading.quote) ||
        has(Heading.wish) ||
        has(Heading.blessing) ||
        has(Heading.god) ||
        has(Heading.devotional) ||
        has(Heading.faithTitle) ||
        has(Heading.otherDay) ||
        has(Heading.family) ||
        _isOwnStory ||
        (has(Heading.name) && words.length < _sentence) ||
        isJoke ||
        isPersonal ||
        _tellsSomething ||
        guards.isNotEmpty ||
        _safety.isNotEmpty ||
        _paperWords.isNotEmpty ||
        everydayPaperWords > 0 ||
        hasFigures) {
      return false;
    }
    if (_trailsOff.hasMatch(_raw) ||
        speaksOfFaith ||
        words.any(_spokenTo.contains) ||
        _calledTo.contains(words.first) ||
        _calledTo.contains(words.last)) {
      return false;
    }
    for (final Match(:start, :end, :meaning) in _book.findMessage(words)) {
      final headings = meaning.headings;
      final said = words.sublist(start, end).join(' ');
      if (headings.contains(Heading.message) ||
          headings.contains(Heading.addressee) ||
          (headings.contains(Heading.messageMaybe) &&
              !_someone.contains(said))) {
        return false;
      }
    }
    final known = List<bool>.of(_known);
    var turns = 0;
    final hints = <String>{};
    for (final Match(:start, :end, :meaning) in _book.findSaying(words)) {
      if (meaning.headings.contains(Heading.noSaying)) return false;
      if (meaning.headings.contains(Heading.saying)) turns++;
      if (meaning.headings.contains(Heading.sayingHint)) {
        hints.add(words.sublist(start, end).join(' '));
      }
      known.fillRange(start, end, true);
    }
    for (final Match(:start, :end) in _book.findNoNames(words)) {
      known.fillRange(start, end, true);
    }
    // Only English spelling shows a name: "quarrels", but not "Gupta Sweets".
    // A word we do not know in Devanagari may be a name.
    var unknown = 0;
    for (final (i, word) in words.indexed) {
      if (known[i]) continue;
      if (!_inSmallLetters.contains(word)) return false;
      unknown++;
    }
    if (unknown * 6 > words.length) return false;
    hints.removeAll(_quoteWords);
    final points = 3 * turns + 2 * quoteWords + hints.length;
    return points >= _sayingPoints;
  }();

  static const int _sayingPoints = 3;

  /// "Dosti wo nahi jo...": the rest was cut off or is still to come, so what
  /// it says is not known.
  static final RegExp _trailsOff = RegExp(r'\.\.|…');

  /// A word of faith of any kind: on the list of words of faith, or one of
  /// [_faith] or [_faithPhrase]. A saying with one is never ticked, whether a
  /// heading says "quote" or not (C46, finding 1; C49).
  late final bool speaksOfFaith =
      has(Heading.god) ||
      has(Heading.devotional) ||
      has(Heading.faithTitle) ||
      namesTheHoly ||
      words.any(_faith.contains) ||
      // As it was written: the rule book takes "praying" for a wrong "paying",
      // and "dharma" for "Sharma" (B81).
      wordsIn(_raw).any(_faith.contains) ||
      _faithPhrase.hasMatch(_raw);

  /// Grace, prayer, blessings, the guru, "the One above", in the spellings
  /// people use for Hindi, Punjabi, Urdu, Marathi and English in Latin letters
  /// and in Devanagari, for every faith alike. Most are not on the list of
  /// words of faith, because a birthday wish has them too ("Bhagwan aapko khush
  /// rakhe"), so they hold only sayings (C46, finding 1 in
  /// `docs/input/safety4.md`; C49). Some are names as well ("Ashish",
  /// "Shraddha"): a saying with a name is not ticked either.
  static final Set<String> _faith = wordsIn(
    // Grace, prayer, blessings, worship.
    'kripa krupa kirpa kirapa kripaa krupaa kirpaa kurpa '
    'prarthana prarthna prarthanaa prathna prathana prarthona prarthanao '
    'aashirwad ashirwad aashirvad ashirvad aashirwaad ashirwaad aashirvaad '
    'ashirvaad asheervad ashirbad aashirbad ashirbaad aashirbaad aashish ashish '
    'aradhana aaradhana upasana pooja puja poojan pujan aarti arti '
    'bhakti bhakt bhagat bhakton bhakto shraddha shradha saburi aastha astha '
    'vrat upvas prasad prasaad punya paap moksha moksh '
    'satsang kirtan bhajan jaap jap japa simran '
    // God, gods and the holy, as Hindus, Muslims, Sikhs, Christians, Jains and
    // Buddhists name them.
    'bhagwan bhagwaan bhagvan bhagoban ishwar ishwor iswar eeshwar ishvar '
    'parmatma paramatma parmeshwar parameshwar prabhu devta devtaon devata '
    'deva devachi devacha devache thakur kadavul andavan devudu '
    'ram raam hari krishna krishn kanha shiv shiva shankar bholenath mahadev '
    'sai saibaba sant santon rishi muni '
    'rab rabb rabba khuda khudaya maula moula mola allah ilahi parwardigar '
    'maalik malik nabi rasool paigambar jannat imaan iman namaz namaaz roza '
    'rozay quran shukr shukar rehmat rahmat rehmet barkat barakat barkatein '
    'ibadat ibaadat ebadat dua duaa duaen duayen duain duaon duao duaaon '
    'mannat '
    'waheguru vaheguru gurbani ardaas ardas mehar meher langar '
    'guru gurudev gurujan gurudeva '
    'jinendra mahavir tirthankar navkar namokar jinvani '
    'buddha buddham dhamma dharma dharm dharam sangha bodhi nirvana metta '
    'god gods lord jesus christ yeshu yesu church bible amen angel angels '
    'prayer prayers pray prays praying prayed faith blessing blessings '
    'blessed almighty divine heaven heavens heavenly grace mercy sin sins '
    'salvation saviour savior holy worship '
    'devotee devotees devotion devotional faithful faiths prayerful godly '
    'divinity holiness sacred worshipping worshipped worshiping worshiped '
    'spiritual spirituality bless blesses bliss miracle miracles religion '
    'religions religious koran mosque masjid mandir temple gurudwara '
    'gurdwara messiah redeemer christian christians christianity muslim '
    'muslims islam islamic hinduism sikh sikhs sikhism jainism buddhism '
    'mahavira geeta gita bhagavad vedas ved radha sita durga saraswati '
    'lakshmi laxmi ganesh ganesha ganpati hanuman vishnu krsna sadhu sadhna '
    'sadhana tapasya aatma atma swarg pujari karma karm '
    'कृपा किरपा प्रार्थना आशीर्वाद आशीष दुआ दुआएं दुआएँ दुआओं रहमत बरकत इबादत जाप '
    'मौला गुरु गुरुदेव प्रभु ईश्वर परमात्मा परमेश्वर भगवान रब वाहेगुरु अल्लाह खुदा '
    'धर्म भक्ति भक्त पूजा सत्संग अरदास मन्नत श्रद्धा सबुरी आस्था व्रत प्रसाद '
    'पुण्य पाप मोक्ष देवता देवा देवाची साईं साई राम हरि कृष्ण शिव शंकर '
    'नमाज रोजा जन्नत ईमान शुक्र मेहर सिमरन गुरबानी महावीर बुद्ध धम्म '
    'आत्मा स्वर्ग साधना साधु तपस्या प्रार्थनाएं प्रार्थनाओं मंदिर मस्जिद गुरुद्वारा '
    'गीता वेद राधा सीता दुर्गा सरस्वती लक्ष्मी गणेश हनुमान विष्णु पुजारी कर्म '
    'धार्मिक आध्यात्मिक चमत्कार',
  ).toSet();

  /// "Upar wala sab dekh raha hai", "Sabka malik ek", "Uski marzi".
  static final RegExp _faithPhrase = RegExp(
    r'\b(?:u|oo)p[ae]r ?wa+l[aeio]n?\b|\bsab ?ka ma+lik\b|\bthe one above\b|'
    r'\b(?:us|un|uss|unn)(?:ki|ke) (?:marzi|marji|mehar|meher|kirpa|kripa)\b|'
    // "The Hindu" is a newspaper, and "kali" alone is black or a bud.
    r'(?<!\bthe )\bhindus?\b|\b(?:ma+|mata|jai) kali\b|\bkali (?:ma+|mata)\b|'
    'ऊपर ?वाल|सबका मालिक|सब का मालिक',
    caseSensitive: false,
  );

  /// "Smile ji", "Dear all": said to people the sender knows.
  static final Set<String> _spokenTo = wordsIn('ji jee dear जी').toSet();

  /// "Laugh more friends", but not "Old friends are like old trees".
  static final Set<String> _calledTo = wordsIn(
    'friends dosto doston mitro mitron दोस्तों मित्रों साथियों मित्रांनो',
  ).toSet();

  /// Words of a caption. In a saying "today" speaks to whoever reads it: "Be
  /// the reason somebody smiles today".
  bool get _isOwnStory {
    for (final Match(:start, :end, :meaning) in _matches) {
      if (!meaning.headings.contains(Heading.ownStory)) continue;
      if (end - start == 1 && _forTheReader.contains(words[start])) continue;
      return true;
    }
    return false;
  }

  static const Set<String> _forTheReader = <String>{'today', 'tonight'};

  /// "Kind words cost little but they are worth a lot": in a saying these
  /// are anybody.
  static final Set<String> _someone = wordsIn('he she they him her them')
      .toSet();

  /// Nothing says "quote", but it is put like one, and nothing on it is about
  /// somebody, for sale or to be done. An advert or a friend's own words can
  /// still sound like this, so it is never ticked.
  late final bool isSaying = () {
    if (_isGreeting ||
        words.length < 4 ||
        words.length > _longSaying ||
        has(Heading.wish) ||
        has(Heading.god) ||
        has(Heading.devotional) ||
        has(Heading.otherDay) ||
        has(Heading.family) ||
        festival != null ||
        isJoke ||
        isPersonal ||
        _tellsSomething ||
        guards.isNotEmpty ||
        hasPaperWords ||
        _count(Heading.noticeMaybe) > 0 ||
        hasFigures) {
      return false;
    }
    final turns = <String>{};
    final hints = <String>{};
    for (final Match(:start, :end, :meaning) in _book.findSaying(words)) {
      final said = words.sublist(start, end).join(' ');
      if (meaning.headings.contains(Heading.noSaying)) return false;
      if (meaning.headings.contains(Heading.saying)) {
        // A whole proverb, and little else.
        if (end - start >= 4 && (end - start) * 2 >= words.length) return true;
        turns.add(said);
      }
      if (meaning.headings.contains(Heading.sayingHint)) hints.add(said);
    }
    hints.removeAll(_quoteWords);
    final points = 3 * turns.length + 2 * quoteWords + hints.length;
    return points >= 4 && points * 4 >= words.length;
  }();

  static const int _longSaying = 40;

  bool get hasFigures => words.any(_figure.hasMatch);

  /// One of them can be in a proverb or a wish: "policy", "a new page".
  bool get hasPaperWords => everydayPaperWords + _paperWords.length > 1;

  /// "My little prince", "to our daughter".
  /// C53: "from Riya", "love Pihu" or "aapka Kabir" on a line of its own, as a
  /// child or a relative signs a card. Not "from all of us", "from our home"
  /// or "love you".
  late final bool isSignedByName = _raw.split('\n').any((line) {
    final said = wordsIn(line);
    return said.length >= 2 &&
        said.length <= 3 &&
        _signOff.contains(said.first) &&
        !_notAName.contains(said[1]);
  });

  // Through `wordsIn`, which reads "l" as "i" as a reader may.
  static final Set<String> _signOff = wordsIn(
    'from love by aapka aapki tumhara tumhari yours',
  ).toSet();
  static final Set<String> _notAName = wordsIn(
    'all us our the team me you family everyone everybody home heart god gods '
    'grace dil sabko today now here there above heaven',
  ).toSet();

  bool get isAboutOwnPeople =>
      has(Heading.family) || has(Heading.ownStory) || words.any(_our.contains);

  static const Set<String> _our = <String>{
    'my', 'our', 'meri', 'mera', 'mere', 'hamari', 'hamara', 'hamare', //
    'मेरी', 'मेरा', 'मेरे', 'हमारी', 'हमारा', 'हमारे',
  };

  bool get knowsNearlyEveryWord =>
      _known.where((known) => !known).length * 6 <= words.length;

  late final Set<String> _quoteWords = <String>{
    for (final match in _matches)
      if (match.meaning.headings.contains(Heading.quoteWord))
        words.sublist(match.start, match.end).join(' '),
  };
  int get quoteWords => _quoteWords.length;

  /// "Jai", "Lord" or "Devi" and then a word we do not know.
  late final bool namesTheHoly = _matches.any(
    (m) =>
        m.meaning.headings.contains(Heading.faithTitle) &&
        m.end < words.length &&
        !_known[m.end],
  );

  /// A greeting around a message of its own, such as "Good morning all, yoga
  /// at the park". For English and Marathi only: our Hindi lists are shorter.
  late final bool isMostlyUnfamiliar = () {
    if (_isMarathi) {
      final unknown = _known.where((known) => !known).length;
      return unknown >= 3 && unknown * 10 >= words.length * 3;
    }
    final hindiInLatin = _matches.where((m) => m.meaning.isHinglish).length;
    var latin = 0;
    var unknown = 0;
    for (final (i, word) in words.indexed) {
      if (isDevanagari(word) || isNumber(word)) continue;
      latin++;
      if (!_known[i]) unknown++;
    }
    return hindiInLatin < 2 && unknown >= 3 && unknown * 10 >= latin * 3;
  }();

  late final bool _isMarathi = _matches.any((m) => m.meaning.isMarathi);

  late final List<bool> _known = () {
    final known = List<bool>.filled(words.length, false);
    for (final match in _matches) {
      known.fillRange(match.start, match.end, true);
    }
    return known;
  }();

  /// "Happy Birthday Rohan", "रोहन को जन्मदिन की बधाई". A card with a name was
  /// made for one person, who may be family.
  late final bool namesSomeoneAtBirthday = () {
    if (has(Heading.name) || has(Heading.family) || _ali.hasMatch(_raw)) {
      return true;
    }
    final isNoName = List<bool>.of(_known);
    // A name can be one letter away from another word: "Pranav" would be read
    // as "pranam". Only the greeting itself may be misread.
    final written = wordsIn(_raw);
    for (final Match(:start, :end, :meaning) in _matches) {
      if (meaning.headings.contains(Heading.birthday) ||
          meaning.headings.contains(Heading.wish)) {
        continue;
      }
      for (var i = start; i < end; i++) {
        if (written[i] != words[i]) isNoName[i] = false;
      }
    }
    for (final Match(:start, :end) in _book.findNoNames(written)) {
      isNoName.fillRange(start, end, true);
    }
    return isNoName.contains(false);
  }();

  /// Read like "all", because l and i look the same.
  static final RegExp _ali = RegExp(r'\bali\b', caseSensitive: false);

  // Digits can be written in Devanagari, and recognition drops or adds spaces.
  static const String _d = '[0-9०-९]';

  static final List<RegExp> _idNumbers = <RegExp>[
    // Aadhaar: 1234 5678 9012. Bank cards: four groups of four.
    RegExp('(?<!$_d)$_d{4}[ -]$_d{4}[ -]$_d{4}(?!$_d)'),
    // PAN.
    RegExp(r'\b[A-Z]{5}[0-9]{4}[A-Z]\b'),
    // IFSC.
    RegExp(r'\b[A-Z]{4}0[A-Z0-9]{6}\b'),
    // The machine-readable lines of a passport.
    RegExp(r'P<[A-Z]{3}'),
  ];

  /// The sign alone is enough: its figures are often misread, or hidden.
  static final RegExp _money = RegExp(
    '₹|(?:\\brs\\.?|\\binr|रु\\.?|रुपये) *$_d|$_d *(?:/-|रुपये|rupees)',
    caseSensitive: false,
  );
  static final RegExp _percent = RegExp('$_d *%');
  static final RegExp _phone = RegExp(
    '(?<!$_d)(?:\\+?91[ -]?)?[6-9६-९]$_d{4}[ -]?$_d{5}(?!$_d)',
  );
  static final RegExp _clock = RegExp(
    '(?<!$_d)$_d{1,2}[:.]$_d{2} *(?:am|pm|a\\.m|p\\.m|बजे|baje)|'
    '(?<!$_d)$_d{1,2} *(?:am\\b|pm\\b|बजे|baje|o.?clock)|'
    '(?<!$_d)$_d{1,2}:$_d{2}(?!$_d)',
    caseSensitive: false,
  );
}
