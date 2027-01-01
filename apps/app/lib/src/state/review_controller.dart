import 'dart:async';
import 'dart:math' as math;

import 'package:contracts/contracts.dart';
import 'package:flutter/foundation.dart';

import 'bin_log.dart';
import 'own_pile.dart';

/// What the app believes about an image on Take a look (B74), in the order in
/// which the groups stand there: the surest first.
enum LookGroup {
  greetings,
  wishes,
  sayings,

  /// The engine saw somebody, or something drawn that looks like a person.
  person,

  /// Everything else, and every group that is too small for a heading.
  rest,

  /// Cards from chats whose writing could not be read (C45).
  unread;

  /// Whether one tap may tick the whole group. Never where somebody may be on
  /// the images or nobody could read them, and never for the rest, because
  /// small groups of both kinds end up there.
  bool get mayTickWhole => switch (this) {
    greetings || wishes || sayings => true,
    person || rest || unread => false,
  };
}

/// Images shown together under one heading, or a whole shelf.
class ReviewGroup {
  ReviewGroup(this.festivalKey)
    : year = null,
      look = null,
      shelf = null,
      isMoment = false;
  ReviewGroup.ofYear(int this.year)
    : festivalKey = null,
      look = null,
      shelf = null,
      isMoment = false;
  ReviewGroup.ofLook(LookGroup this.look)
    : festivalKey = null,
      year = null,
      shelf = null,
      isMoment = false;
  ReviewGroup.ofShelf(Shelf this.shelf)
    : festivalKey = null,
      year = null,
      look = null,
      isMoment = false;
  ReviewGroup.ofMoment()
    : festivalKey = null,
      year = null,
      look = null,
      shelf = null,
      isMoment = true;

  /// Several of the person's own shots of one moment, the sharpest first.
  final bool isMoment;

  /// Null everywhere but where the ticked images of all shelves stand together.
  final Shelf? shelf;

  /// Null on every shelf but Take a look.
  final LookGroup? look;

  bool get isUnread => look == LookGroup.unread;

  /// Null on every shelf but festivals.
  final String? festivalKey;

  /// Null everywhere but among screenshots and posters.
  final int? year;
  final List<Finding> items = <Finding>[];
}

/// The items of one shelf, or the person's videos, screenshots or posters, and
/// which of them are ticked.
///
/// Listeners hear when the items change. [ticks] tells only about ticks, so
/// that a tap does not rebuild a grid of 10,000 images.
class ReviewController extends ChangeNotifier {
  ReviewController(
    EngineApi engine,
    Shelf this.shelf, {
    this.binLog,
    bool tickLookGroups = tickLookGroupsByDefault,
    this.only,
  }) : assert(only == null || shelf == Shelf.notSure, 'only Take a look'),
       _engine = engine,
       _looks = tickLookGroups && shelf == Shelf.notSure
           ? switch (engine) {
               final CarefulLookApi looks => looks,
               _ => null,
             }
           : null,
       _own = null,
       isVideos = false,
       isPosters = false,
       isNews = false,
       isGreetings = false,
       isEverything = false,
       _fetch = ((offset, limit) =>
           engine.findings(shelf, offset: offset, limit: limit));

  /// The person's videos, largest first as the engine gives them. A copy that
  /// may be ticked in advance is ticked; the rest wait for the person.
  ReviewController.videos(this._engine, VideoApi videos, {this.binLog})
    : shelf = null,
      only = null,
      isVideos = true,
      isPosters = false,
      isNews = false,
      isGreetings = false,
      isEverything = false,
      _looks = null,
      _own = null,
      _fetch = ((offset, limit) => videos.videos(offset: offset, limit: limit));

  /// Only the videos that look like greetings. None is ever ticked without a
  /// tap, also not a copy: the app has seen only a few still pictures of each.
  ReviewController.videoGreetings(this._engine, VideoApi videos, {this.binLog})
    : shelf = null,
      only = null,
      isVideos = true,
      isPosters = false,
      isNews = false,
      isGreetings = true,
      isEverything = false,
      _looks = null,
      _own = null,
      _fetch = ((offset, limit) async =>
          (await greetingVideos(videos)).skip(offset).take(limit).toList());

  /// The videos that look like greetings, largest first. Nothing that is kept
  /// safe.
  static Future<List<Finding>> greetingVideos(VideoApi videos) async =>
      <Finding>[
        for (final finding in await videos.videos(limit: _everything))
          if (finding.guards.isEmpty && finding.reasons.any(_greets.contains))
            finding,
      ];

  static const Set<Reason> _greets = <Reason>{
    Reason.greetingText,
    Reason.festivalText,
    Reason.birthdayText,
    Reason.quoteText,
  };

  /// The screenshots that are on no shelf, by year and the oldest first. None
  /// is ever ticked without a tap, whatever the engine says.
  ReviewController.screenshots(
    this._engine,
    ScreenshotApi screenshots, {
    this.binLog,
  }) : shelf = null,
       only = null,
       isVideos = false,
       isPosters = false,
       isNews = false,
       isGreetings = false,
       isEverything = false,
       _looks = null,
       _own = null,
       _fetch = ((offset, limit) =>
           screenshots.screenshots(offset: offset, limit: limit));

  /// Posters and announcements whose day has passed, by year and the oldest
  /// first. None is ever ticked without a tap, whatever the engine says.
  ReviewController.posters(this._engine, PosterApi posters, {this.binLog})
    : shelf = null,
      only = null,
      isVideos = false,
      isPosters = true,
      isNews = false,
      isGreetings = false,
      isEverything = false,
      _looks = null,
      _own = null,
      _fetch = ((offset, limit) =>
          posters.posters(offset: offset, limit: limit));

  /// The person's own photos: several shots of one moment, or the blurred and
  /// dark ones by year (B78). None is ever ticked without a tap, whatever the
  /// engine says.
  ReviewController.own(this._engine, OwnPile own, {this.binLog})
    : shelf = null,
      only = null,
      isVideos = false,
      isPosters = false,
      isNews = false,
      isGreetings = false,
      isEverything = false,
      _looks = null,
      _own = own,
      _fetch = own.read;

  /// News, tips and messages from chats that came more than a month ago, by
  /// year and the oldest first (C51). None is ever ticked without a tap,
  /// whatever the engine says.
  ReviewController.news(this._engine, NewsApi news, {this.binLog})
    : shelf = null,
      only = null,
      isVideos = false,
      isPosters = false,
      isNews = true,
      isGreetings = false,
      isEverything = false,
      _looks = null,
      _own = null,
      _fetch = ((offset, limit) => news.news(offset: offset, limit: limit));

  /// What is ticked in advance on all shelves together, shelf by shelf (B77).
  ReviewController.everything(this._engine, {this.binLog})
    : shelf = null,
      only = null,
      isVideos = false,
      isPosters = false,
      isNews = false,
      isGreetings = false,
      isEverything = true,
      _looks = null,
      _own = null,
      _fetch = _picksOf(_engine);

  static Future<List<Finding>> Function(int, int) _picksOf(EngineApi engine) {
    var picks = const <Finding>[];
    return (offset, limit) async {
      // The later pages belong to the same answer as the first.
      if (offset == 0) {
        picks = <Finding>[
          for (final ShelfSummary(:shelf, :tickedCount)
              in await engine.shelves())
            if (tickedCount > 0)
              ...(await engine.findings(
                shelf,
                limit: _everything,
              )).where((f) => f.tickedInAdvance),
        ];
      }
      return picks.skip(offset).take(limit).toList();
    };
  }

  /// "Tick all" for the surer groups on Take a look. The owner said yes to it on
  /// 30 December, but never for images with a person (B75).
  static const bool tickLookGroupsByDefault = true;

  static const int _page = 500;
  static const int _everything = 1 << 30;

  final EngineApi _engine;
  final Future<List<Finding>> Function(int offset, int limit) _fetch;

  /// The one group of Take a look that is shown here, or null for all (B83).
  final LookGroup? only;

  /// Null for videos, screenshots, posters and news, which are on no shelf, and for
  /// all shelves together.
  final Shelf? shelf;

  final bool isVideos;

  final bool isPosters;

  /// News, tips and messages from chats (C51).
  final bool isNews;

  /// The ticked images of all shelves.
  final bool isEverything;

  bool get isScreenshots =>
      shelf == null &&
      !isVideos &&
      !isPosters &&
      !isNews &&
      !isEverything &&
      !isOwn;

  /// Null everywhere but among the person's own photos.
  final OwnPile? _own;

  bool get isOwn => _own != null;

  /// Several shots of one moment, group by group.
  bool get isAlike => _own?.isAlike ?? false;

  /// The blurred and dark ones among the person's own photos.
  bool get isBlurred => isOwn && !isAlike;

  /// Shown by year, and never ticked in advance.
  bool get isByYear => isScreenshots || isPosters || isNews || isBlurred;

  /// Only the videos that look like greetings.
  final bool isGreetings;

  /// Says which images on Take a look one tap may tick. Null where no group
  /// there has such a button, also with an engine that cannot say it.
  final CarefulLookApi? _looks;
  StreamSubscription<CarefulLook>? _looking;

  /// Those on which the careful look has found nobody. Only these are ticked
  /// together with others.
  Set<String> _passed = const <String>{};

  /// That look is still going on, so a group may have more to tick soon.
  bool get isLooking => _looking != null;

  bool get _ticksLookGroups => _looks != null;

  /// Nothing here is ticked in advance, and one tap ticks a whole group.
  bool get _isAllByHand =>
      isByYear || isAlike || isGreetings || _ticksLookGroups;

  /// Whether any group here has a button that ticks all of it.
  bool get hasTickAll => _groups.any(_mayTickWhole);

  bool _mayTickWhole(ReviewGroup group) =>
      _isAllByHand && (group.look?.mayTickWhole ?? true);

  /// Knows which images the person brought back from the bin.
  final BinLog? binLog;
  Set<String> _broughtBack = const <String>{};

  /// Outlives this screen, so that a tick the person took off does not come
  /// back when they open the shelf again.
  late final Set<String> _takenOff = binLog?.tickTakenOff ?? <String>{};

  final Map<String, Finding> _items = <String, Finding>{};
  final Set<String> _ticked = <String>{};

  /// Ticked with a tap of its own. Only the person takes such a tick away.
  final Set<String> _byHand = <String>{};

  /// Decided one by one in a swipe. These go in one move, however many there
  /// are: the person has given their time already.
  final Set<String> _swiped = <String>{};

  /// What the engine would no longer offer, as of the last [checkTicks].
  Set<String> _takenBack = const <String>{};
  int _checks = 0;
  int _checked = 0;
  final ValueNotifier<int> _ticks = ValueNotifier<int>(0);
  int _tickedBytes = 0;
  bool _disposed = false;

  Listenable get ticks => _ticks;

  final Map<String, int> _times = <String, int>{};

  /// How many images of its group are on the shelf, on the copy that stays.
  /// Null for every other image.
  int? timesHere(Finding finding) {
    if (shelf != Shelf.copies || !finding.isBestCopy) return null;
    final times = _times[finding.copyGroup] ?? 1;
    return times > 1 ? times : null;
  }

  List<ReviewGroup> _groups = const <ReviewGroup>[];
  List<ReviewGroup> get groups => _groups;
  bool get isEmpty => _items.isEmpty;
  int get itemCount => _items.length;

  bool _loading = true;
  bool get isLoading => _loading;

  bool _failed = false;
  bool get hasFailed => _failed;

  bool get canPick => shelf != Shelf.protected;

  /// Videos that are kept safe stand among the others, but cannot be ticked.
  /// The same holds for a screenshot or a poster, should one ever be among them.
  bool canTick(Finding finding) =>
      canPick && !(shelf == null && finding.shelf == Shelf.protected);

  bool isTicked(String id) => _ticked.contains(id);
  int get tickedCount => _ticked.length;
  int get tickedBytes => _tickedBytes;

  List<String> get tickedIds => List<String>.unmodifiable(_ticked);

  /// How many go in one move when [limit] is the most, or all with null. What
  /// was swiped away comes on top.
  int countInMove(int? limit) => limit == null
      ? tickedCount
      : _swiped.length + math.min(limit, tickedCount - _swiped.length);

  /// The next ones to move, in the order in which they stand here.
  List<String> nextMove(int? limit) {
    var left = limit ?? tickedCount;
    return <String>[
      for (final group in _groups)
        for (final Finding(item: MediaItem(:id)) in group.items)
          if (_swiped.contains(id) || _ticked.contains(id) && left-- > 0) id,
    ];
  }

  int bytesOf(Iterable<String> ids) =>
      ids.fold(0, (sum, id) => sum + (_items[id]?.item.bytes ?? 0));

  /// After a move that leaves others ticked: the [moved] ones are gone from
  /// here. The [failed] ones stay without a tick, or they would be first in
  /// line again and hold up all that follow.
  void afterMove({
    required Iterable<String> moved,
    required Iterable<String> failed,
  }) {
    for (final id in failed) {
      if (_items.containsKey(id)) _set(id, false);
    }
    final gone = moved.where(_items.containsKey).toSet();
    for (final id in gone) {
      _set(id, false);
      _items.remove(id);
    }
    if (isAlike) {
      // One that is left alone has nothing beside it any more.
      _own?.forget(gone);
      final left = <String>{
        for (final group in _groups)
          if (group.items.where((f) => !gone.contains(f.item.id)) case final few
              when few.length < 2)
            ...few.map((f) => f.item.id),
      };
      for (final id in left) {
        _set(id, false);
        _items.remove(id);
      }
      _groups = _grouped();
    } else if (shelf == Shelf.copies) {
      // How often each one is there has changed.
      _groups = _grouped();
    } else {
      // The headings stay as they are, also of a group that has become small.
      for (final group in _groups) {
        group.items.removeWhere((f) => gone.contains(f.item.id));
      }
      _groups = <ReviewGroup>[
        for (final group in _groups)
          if (group.items.isNotEmpty) group,
      ];
    }
    notifyListeners();
    _ticks.value++;
  }

  /// Goes on for as long as this shelf is open, or until every image had it.
  void _lookCarefully() {
    if (_looking != null || _items.isEmpty) return;
    _looking = _looks?.lookCarefully().listen(
      (now) {
        if (setEquals(now.passed, _passed)) return;
        _passed = now.passed;
        _ticks.value++;
      },
      // Those that did not have it are then left out.
      onError: (Object _) {},
      onDone: () {
        _looking = null;
        if (!_disposed) _ticks.value++;
      },
    );
  }

  Future<void> load() async {
    _loading = true;
    _failed = false;
    notifyListeners();
    try {
      _broughtBack = await binLog?.broughtBack() ?? const <String>{};
      var offset = 0;
      while (true) {
        final page = await _fetch(offset, _page);
        if (_disposed) return;
        for (final finding in page) {
          final id = finding.item.id;
          if (_items.containsKey(id)) continue;
          if (only != null && lookOf(finding) != only) continue;
          _items[id] = finding;
          if (_isPick(finding) && !_takenOff.contains(id)) _set(id, true);
        }
        // Shows the first page at once and the rest when it is complete, so
        // that images do not change places again and again.
        final first = offset == 0;
        _loading = page.length == _page;
        // Copies wait for the rest: only then is it known which came most often.
        // So does Take a look, or a later page would push the groups down.
        if (!_loading ||
            first && shelf != Shelf.copies && shelf != Shelf.notSure) {
          _groups = _grouped();
          notifyListeners();
          _ticks.value++;
        }
        if (!_loading) return _lookCarefully();
        offset += _page;
      }
    } on Exception {
      if (_disposed) return;
      _loading = false;
      _failed = true;
      // Shows every image that did arrive. Otherwise some would be ticked, and
      // moved, without the person ever seeing them.
      _groups = _grouped();
      notifyListeners();
      _ticks.value++;
    }
  }

  /// Reads the shelf again and takes away every tick that the engine no longer
  /// gives, unless the person made it with a tap of its own. The search can
  /// learn more about an image while its shelf is open. On Take a look a tick
  /// from "Tick all" also goes when the image no longer has a careful look on
  /// which nobody was found. No tick is ever added, and the images stay where
  /// they are.
  ///
  /// Throws when the engine cannot answer. The ticks are then as they were.
  Future<void> checkTicks() async {
    final number = ++_checks;
    // All at once: between two pages an image could move up and be missed.
    final now = <String>{
      for (final finding in await _fetch(0, _everything))
        if (isOwn
            ? _own!.goesInOneTap(finding.item.id)
            : _isAllByHand
            ? finding.guards.isEmpty && _staysInOneTap(finding)
            : finding.tickedInAdvance)
          finding.item.id,
    };
    final passed = await _passedNow();
    // An older answer never replaces a newer one.
    if (_disposed || number < _checked) return;
    _checked = number;
    _passed = passed;
    _takenBack = _items.keys.where((id) => !now.contains(id)).toSet();
    for (final id in _ticked.difference(_byHand)) {
      if (_takenBack.contains(id) || _ticksLookGroups && !passed.contains(id)) {
        _set(id, false);
      }
    }
    _ticks.value++;
  }

  /// Asks again on which images nobody was found: the look that this shelf
  /// listened to may be over, and a search can have found an image changed since.
  Future<Set<String>> _passedNow() async {
    final looks = _looks;
    if (looks == null) return _passed;
    // It tells at once how far it is. More is not needed here.
    final now = await looks.lookCarefully().firstWhere(
      (_) => true,
      orElse: () => CarefulLook(passed: _passed, waiting: 0),
    );
    return now.passed;
  }

  void toggle(String id) => setTicked(id, !_ticked.contains(id));

  /// The person's own choice about one image.
  void setTicked(String id, bool ticked, {bool swiped = false}) {
    final finding = _items[id];
    if (finding == null || !canTick(finding)) return;
    _choose(id, ticked);
    if (ticked) _byHand.add(id);
    if (ticked && swiped) _swiped.add(id);
    _ticks.value++;
  }

  bool isByHand(String id) => _byHand.contains(id);

  /// Ticks again what was ticked in advance, unless the engine has taken that
  /// back in the meantime.
  void tickPick(String id) {
    final finding = _items[id];
    if (finding == null || !_isPick(finding)) return;
    _choose(id, true);
    _ticks.value++;
  }

  /// Neither ticked nor kept by the person, in the order of the grid.
  List<Finding> get undecided => <Finding>[
    for (final group in _groups)
      for (final finding in group.items)
        if (!_ticked.contains(finding.item.id) &&
            !finding.guards.contains(Guard.keptByUser))
          finding,
  ];

  /// The person has kept every one, so there is nothing left to decide.
  bool get allKept => _groups.every(
    (group) => group.items.every((f) => f.guards.contains(Guard.keptByUser)),
  );

  /// The person wants these kept, so the app will not suggest them again. The
  /// contract has no way back from this.
  Future<void> keep(List<String> ids) async {
    if (ids.isEmpty) return;
    try {
      await _engine.keep(ids);
    } on Exception {
      // They stay where they are, and the app will ask about them again.
      return;
    }
    if (_disposed) return;
    for (final id in ids) {
      final finding = _items[id];
      if (finding == null) continue;
      _items[id] = finding.withGuard(Guard.keptByUser);
      _set(id, false);
    }
    _ticks.value++;
    _groups = _grouped();
    notifyListeners();
  }

  bool hasTicks(ReviewGroup group) =>
      group.items.any((f) => _ticked.contains(f.item.id));

  bool hasPicks(ReviewGroup group) => canPick && group.items.any(_isPick);

  void untickAll(ReviewGroup group) {
    for (final finding in group.items) {
      if (isTicked(finding.item.id)) _choose(finding.item.id, false);
    }
    _ticks.value++;
  }

  /// Ticks only what may be ticked in advance. Everything else needs its own
  /// tap.
  void tickPicks(ReviewGroup group) {
    for (final finding in group.items) {
      if (_isPick(finding)) _choose(finding.item.id, true);
    }
    _ticks.value++;
  }

  /// What one tap on a year, or on all greetings, ticks: all but the ones that
  /// are kept safe, and the ones that the person once brought back. Those need
  /// their own tap. On Take a look also all that had no careful look for people,
  /// or on which it found somebody.
  Iterable<Finding> _inOneTap(ReviewGroup group) => group.items.where(
    (f) =>
        canTick(f) &&
        // Each of them has the camera's guard. The engine says which may go.
        (_own?.goesInOneTap(f.item.id) ?? f.guards.isEmpty) &&
        !f.guards.contains(Guard.keptByUser) &&
        !(isAlike && _wouldLeaveNone(group, f)) &&
        _staysInOneTap(f) &&
        (!_ticksLookGroups || _passed.contains(f.item.id)) &&
        !_broughtBack.contains(f.item.id) &&
        !_takenBack.contains(f.item.id),
  );

  /// The sharpest shot of a moment stays. When the person has ticked that one,
  /// "the others" would be all that is left, so each then needs its own tap.
  bool _wouldLeaveNone(ReviewGroup group, Finding finding) =>
      identical(finding, group.items.first) ||
      _ticked.contains(group.items.first.item.id);

  /// How many images one tap on [group] would tick now.
  int countInOneTap(ReviewGroup group) => _mayTickWhole(group)
      ? _inOneTap(group).where((f) => !_ticked.contains(f.item.id)).length
      : 0;

  /// On Take a look, whether the engine still puts [finding] where one tap may
  /// tick it, and nothing on it looks like a message to this person.
  bool _staysInOneTap(Finding finding) =>
      shelf != Shelf.notSure ||
      finding.confidence > _perhapsPersonal && lookOf(finding).mayTickWhole;

  bool canTickWhole(ReviewGroup group) =>
      _mayTickWhole(group) &&
      _inOneTap(group).any((f) => !_ticked.contains(f.item.id));

  void tickWhole(ReviewGroup group) {
    if (!_mayTickWhole(group)) return;
    for (final finding in _inOneTap(group)) {
      _choose(finding.item.id, true);
    }
    _ticks.value++;
  }

  /// The contract holds the rule for ticking in advance. An image that the
  /// person once brought back needs their own tap.
  bool _isPick(Finding finding) =>
      !_isAllByHand &&
      finding.tickedInAdvance &&
      !_broughtBack.contains(finding.item.id) &&
      !_takenBack.contains(finding.item.id);

  /// A tick that the person sets or takes off, alone or with a whole group.
  void _choose(String id, bool ticked) {
    ticked ? _takenOff.remove(id) : _takenOff.add(id);
    _set(id, ticked);
  }

  void _set(String id, bool ticked) {
    if (!ticked) {
      _byHand.remove(id);
      _swiped.remove(id);
    }
    if (!(ticked ? _ticked.add(id) : _ticked.remove(id))) return;
    final bytes = _items[id]!.item.bytes;
    _tickedBytes += ticked ? bytes : -bytes;
  }

  /// A card from a chat on Take a look whose writing nobody could read: none
  /// of its reasons comes from its words, and the engine gives it less than
  /// any other image there (`DecisionRules.unreadCard`, 30, against 40 or
  /// more).
  static bool isUnreadCard(Finding finding) =>
      finding.shelf == Shelf.notSure &&
      finding.confidence < _leastFromWords &&
      finding.reasons.contains(Reason.designedCard) &&
      !finding.reasons.any(_fromWords.contains);

  static const int _leastFromWords = 40;

  static const Set<Reason> _fromWords = <Reason>{
    Reason.greetingText,
    Reason.festivalText,
    Reason.birthdayText,
    Reason.quoteText,
    Reason.devotionalText,
    Reason.sameImageAgain,
  };

  /// What the engine gives an image with somebody on it (`DecisionRules`).
  /// A few images with nobody on them get the same, so the heading says
  /// "perhaps". `b74_groups_test.dart` asks the real rules.
  static const int _withPerson = 50;

  /// What it gives words that may be a message or a notice for this person,
  /// also when a greeting stands above them.
  static const int _perhapsPersonal = 40;

  /// Fewer images than this get no heading of their own.
  static const int leastInGroup = 3;

  /// Where an image on Take a look belongs, by what the engine says about it.
  static LookGroup lookOf(Finding finding) {
    if (isUnreadCard(finding)) return LookGroup.unread;
    final reasons = finding.reasons;
    if (reasons.contains(Reason.devotionalText)) return LookGroup.rest;
    if (finding.confidence == _withPerson && reasons.any(_fromWords.contains)) {
      return LookGroup.person;
    }
    if (reasons.contains(Reason.greetingText)) return LookGroup.greetings;
    if (reasons.contains(Reason.festivalText) ||
        reasons.contains(Reason.birthdayText)) {
      return LookGroup.wishes;
    }
    if (reasons.contains(Reason.quoteText)) return LookGroup.sayings;
    return LookGroup.rest;
  }

  /// The surest first, each in the order of the engine. A small group goes to
  /// the rest, but cards that nobody could read always stand alone.
  List<ReviewGroup> _byLook() {
    if (only case final LookGroup look) {
      return <ReviewGroup>[
        ReviewGroup.ofLook(look)..items.addAll(_items.values),
      ];
    }
    final sizes = <LookGroup, int>{};
    for (final finding in _items.values) {
      sizes.update(lookOf(finding), (n) => n + 1, ifAbsent: () => 1);
    }
    final groups = <LookGroup, ReviewGroup>{};
    for (final finding in _items.values) {
      var look = lookOf(finding);
      if (look != LookGroup.unread && sizes[look]! < leastInGroup) {
        look = LookGroup.rest;
      }
      groups
          .putIfAbsent(look, () => ReviewGroup.ofLook(look))
          .items
          .add(finding);
    }
    return <ReviewGroup>[for (final look in LookGroup.values) ?groups[look]];
  }

  List<ReviewGroup> _grouped() {
    if (_items.isEmpty) return const <ReviewGroup>[];
    if (shelf == Shelf.festivals) {
      final groups = <String?, ReviewGroup>{};
      for (final finding in _items.values) {
        final key = finding.festivalKey;
        groups.putIfAbsent(key, () => ReviewGroup(key)).items.add(finding);
      }
      // Images without a known festival come last.
      final other = groups.remove(null);
      return <ReviewGroup>[...groups.values, ?other];
    }
    if (isEverything) {
      final shelves = <Shelf, ReviewGroup>{};
      for (final finding in _items.values) {
        shelves
            .putIfAbsent(
              finding.shelf,
              () => ReviewGroup.ofShelf(finding.shelf),
            )
            .items
            .add(finding);
      }
      return shelves.values.toList();
    }
    if (isAlike) {
      final moments = <String?, ReviewGroup>{};
      for (final finding in _items.values) {
        moments
            .putIfAbsent(finding.copyGroup, ReviewGroup.ofMoment)
            .items
            .add(finding);
      }
      return moments.values.toList();
    }
    if (isByYear) {
      final years = <int, ReviewGroup>{};
      for (final finding in _items.values) {
        final year = finding.item.addedAt.year;
        years
            .putIfAbsent(year, () => ReviewGroup.ofYear(year))
            .items
            .add(finding);
      }
      return <ReviewGroup>[
        for (final year in years.keys.toList()..sort()) years[year]!,
      ];
    }
    if (shelf == Shelf.notSure) return _byLook();
    final all = ReviewGroup(null);
    // Videos stay largest first, as the engine sends them.
    if (shelf != Shelf.copies) {
      return <ReviewGroup>[all..items.addAll(_items.values)];
    }
    // Copies of one image stand together, the one that stays first.
    final copies = <String, List<Finding>>{};
    for (final finding in _items.values) {
      final same = copies.putIfAbsent(
        finding.copyGroup ?? finding.item.id,
        () => <Finding>[],
      );
      finding.isBestCopy ? same.insert(0, finding) : same.add(finding);
    }
    _times
      ..clear()
      ..addAll(copies.map((group, same) => MapEntry(group, same.length)));
    // The ones that came most often first, and the newest of those.
    final often = <int, List<List<Finding>>>{};
    for (final same in copies.values) {
      often.putIfAbsent(same.length, () => <List<Finding>>[]).add(same);
    }
    for (final times in often.keys.toList()..sort((a, b) => b - a)) {
      often[times]!.forEach(all.items.addAll);
    }
    return <ReviewGroup>[all];
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(_looking?.cancel());
    _ticks.dispose();
    super.dispose();
  }
}
