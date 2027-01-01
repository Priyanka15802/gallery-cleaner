import 'dart:async';

import 'package:contracts/contracts.dart';
import 'package:flutter/foundation.dart';

import '../../l10n/app_text.dart';
import 'phone_notes.dart';
import 'places.dart';
import 'search_behind.dart';

/// How many screenshots are on no shelf, how large they are, and from when the
/// oldest is.
typedef Screenshots = ({int count, int bytes, DateTime oldest});

/// What was found among the person's own photos so far (B78).
typedef OwnPhotos = ({AlikeSummary alike, BlurredSummary blurred});

/// Runs the scan and keeps the shelves up to date while it works.
class ScanController extends ChangeNotifier {
  ScanController(this._engine, this._notes, {this.now = DateTime.now}) {
    // Before the first search, so that the screens know it from the start.
    unawaited(_behind.ask().whenComplete(_notify));
  }

  /// Often enough to see shelves grow, seldom enough to stay smooth.
  static const Duration refreshEvery = Duration(milliseconds: 300);

  /// Enough picked images for a first clean that is worth it.
  static const int firstWinFrom = 50;

  /// Enough when more take too long: after [firstWinWait], and for exact
  /// copies as soon as they are known.
  static const int firstWinLeast = 10;
  static const Duration firstWinWait = Duration(minutes: 1);

  /// New pictures slide in at most every so many refreshes, to stay calm.
  static const int _picturesEvery = 5;

  /// Seen once on Android 11: right after the person allowed photos, the phone
  /// listed none of the 163 it had. So an empty list is asked for once more.
  static const Duration emptyWait = Duration(seconds: 3);

  static const String _cleaned = 'first_clean_done';
  static const String _stopNote = 'search_stopped';

  /// Whoever comes back later than this sees what has come in since. Sooner, it
  /// is still the same visit.
  static const Duration sameVisit = Duration(minutes: 30);

  /// After so long the shelves on the screen are those of an earlier visit.
  static const Duration longAgo = Duration(hours: 4);

  final EngineApi _engine;
  final PhoneNotes _notes;
  final DateTime Function() now;
  late final SearchBehind _behind = SearchBehind(_engine);

  /// Whether a search goes on while the person uses other apps.
  bool get goesOnBehind => _behind.isPossible;

  /// The words for the phone's own notification of a search.
  void speak(AppText text) => unawaited(_behind.speak(text));

  StreamSubscription<ScanProgress>? _running;
  Completer<void>? _ended;
  Timer? _untilRefresh;
  bool _missedRefresh = false;
  int _refreshes = 0;
  int _shown = 0;
  bool _again = false;
  bool _askedTwice = false;
  Timer? _untilAgain;
  bool _disposed = false;

  ScanProgress? _progress;
  ScanProgress? get progress => _progress;

  List<ShelfSummary> _shelves = const <ShelfSummary>[];

  /// While the scan runs, a shelf keeps its place and new ones come after it,
  /// so nothing moves away under a finger. Afterwards those with new images are
  /// first, and then the largest.
  /// What is kept safe is then last. While the scan runs it keeps its place
  /// too, and waits for a first shelf of forwards, so that it never leads.
  List<ShelfSummary> get shelves => _shelves;

  /// False when there is nothing but what is kept safe.
  bool get hasForwards => _shelves.any((s) => s.shelf != Shelf.protected);

  bool get isRunning => _running != null;

  /// The last search was not shown a single image, forward or not.
  bool get sawNothing =>
      _progress?.stage == ScanStage.done && _progress?.total == 0;

  bool _isStopping = false;

  /// The person pressed Stop and the engine is finishing its last step.
  bool get isStopping => _isStopping;

  /// The person pressed Stop, now or before the app was last closed. Until they
  /// say so, no search begins, because the phone could also go on with it while
  /// the app is closed.
  bool _isStopped = false;

  /// Stopped before the app was closed. What was found then may be out of date:
  /// the copy that stays may be gone, or an image may be a favourite now. So no
  /// shelf is shown before the phone's list has been read again.
  bool _isOutOfDate = false;

  Future<void> _writeStopped({required bool stopped}) async {
    try {
      await _notes.write(_stopNote, stopped ? 'yes' : null);
    } on Exception {
      // Then the next start of the app may get it wrong once.
    }
  }

  static const String _visits = 'visits';

  /// When the search of the visit before this one was over, and the last one.
  /// Null until there was one.
  DateTime? _before;
  DateTime? _last;

  /// How many images on each shelf came in since the visit before this one.
  Map<Shelf, int> _news = const <Shelf, int>{};

  /// How many images on [shelf] are new. None while a search runs, when the
  /// phone was never searched before, and among what is kept safe, where the
  /// person's own photos are.
  int news(Shelf shelf) => isRunning ? 0 : _news[shelf] ?? 0;

  /// The same for all shelves together.
  int get allNews => isRunning ? 0 : _news.values.fold(0, (sum, n) => sum + n);

  bool _isSameVisit(DateTime last) => now().difference(last).abs() < sameVisit;

  /// A search was over once, on this visit or an earlier one.
  bool get wasHere => _last != null;

  /// Reads when the person was here last.
  Future<void> load() async {
    try {
      final saved = (await _notes.read(_visits))?.split(' ');
      _before = DateTime.tryParse(saved?.first ?? '');
      _last = DateTime.tryParse(saved?.last ?? '');
    } on Exception {
      // As if this was the first visit.
    }
  }

  /// A search has just seen everything that is on the phone.
  Future<void> _noteVisit() async {
    try {
      if (_last case final DateTime last when !_isSameVisit(last)) {
        _before = last;
      }
      _last = now();
      await _notes.write(
        _visits,
        <DateTime>[?_before, _last!].map((t) => t.toIso8601String()).join(' '),
      );
    } on Exception {
      // Then the next visit may call too much new, or nothing.
    }
  }

  Future<Map<Shelf, int>> _readNews(List<ShelfSummary> shelves) async {
    final before = _before;
    if (before == null || isRunning || _progress?.stage != ScanStage.done) {
      return const <Shelf, int>{};
    }
    const page = 120;
    final news = <Shelf, int>{};
    try {
      for (final ShelfSummary(:shelf, :count) in shelves) {
        if (shelf == Shelf.protected) continue;
        var found = 0;
        // The newest come first.
        for (var from = 0; from < count; from += page) {
          final items = await _engine.findings(
            shelf,
            offset: from,
            limit: page,
          );
          final fresh = items.where((f) => f.item.addedAt.isAfter(before));
          found += fresh.length;
          if (fresh.length < page) break;
        }
        news[shelf] = found;
      }
    } on Exception {
      // The shelves then do without.
    }
    return news;
  }

  /// The person is back after hours, and what is on the shelves may be out of
  /// date: a phone can keep the app open for days.
  bool get isLongAgo {
    final last = _last;
    return last != null &&
        !isRunning &&
        !_isStopped &&
        now().difference(last).abs() >= longAgo;
  }

  int get pickedCount => _shelves.fold(0, (sum, s) => sum + s.tickedCount);
  int get pickedBytes => _shelves.fold(0, (sum, s) => sum + s.tickedBytes);

  /// Null until the phone's note has been read.
  bool? _hasCleaned;
  Shelf? _first;
  Shelf? _look;
  Timer? _untilLess;
  bool _lessIsEnough = false;

  /// The person has never moved an image to the bin, so the first clean is
  /// what matters now.
  bool get beforeFirstClean => _hasCleaned == false;

  /// The person has moved images to the bin before.
  bool get afterFirstClean => _hasCleaned ?? false;

  /// A shelf that is ready for the first clean. It stays the same one
  /// once it was offered, also after the scan.
  ShelfSummary? get firstWin => _found(_first);

  /// Where the person can begin when [firstWinWait] is over and too little is
  /// picked for a [firstWin]: the fullest shelf, picked or not. Only while
  /// the scan runs. Afterwards the shelves speak for themselves.
  ShelfSummary? get firstLook => _found(_look);

  ShelfSummary? _found(Shelf? shelf) {
    for (final s in _shelves) {
      if (s.shelf == shelf) return s;
    }
    return null;
  }

  Future<void> firstCleanDone() async {
    _hasCleaned = true;
    _first = null;
    _look = null;
    _notify();
    try {
      await _notes.write(_cleaned, 'yes');
    } on Exception {
      // Then it is offered once more after the next start.
    }
  }

  Future<void> _readCleaned() async {
    var cleaned = false;
    try {
      cleaned = await _notes.read(_cleaned) != null;
    } on Exception {
      // As if it was never written.
    }
    _hasCleaned ??= cleaned;
    _chooseFirst();
    _notify();
  }

  void _chooseFirst() {
    _chooseReady();
    _chooseLook();
  }

  void _chooseLook() {
    if (!beforeFirstClean || !isRunning || !_lessIsEnough || _first != null) {
      _look = null;
      return;
    }
    // The one that is offered already stays when another is just as full.
    var fullest = firstLook;
    for (final s in _shelves) {
      // Nobody is led to clear images of faith first of all.
      if (s.shelf != Shelf.devotional &&
          s.shelf != Shelf.protected &&
          s.count > (fullest?.count ?? 0)) {
        fullest = s;
      }
    }
    _look = fullest?.shelf;
  }

  void _chooseReady() {
    if (!beforeFirstClean) {
      _first = null;
      return;
    }
    if ((firstWin?.tickedCount ?? 0) >= firstWinLeast) return;
    _first = null;
    if (!isRunning) return;
    ShelfSummary? fullest;
    for (final s in _shelves) {
      if (s.shelf == Shelf.copies &&
          _progress?.stage == ScanStage.reading &&
          s.tickedCount >= firstWinLeast) {
        _first = s.shelf;
        return;
      }
      if (s.tickedCount > (fullest?.tickedCount ?? 0)) fullest = s;
    }
    final enough = _lessIsEnough ? firstWinLeast : firstWinFrom;
    if (fullest != null && fullest.tickedCount >= enough) {
      _first = fullest.shelf;
    }
  }

  /// Where the listed images came from. Null until the phone has listed them
  /// all, and with an engine that cannot say.
  Map<MediaSource, Place>? _places;
  Map<MediaSource, Place>? get places => _places;
  bool _askedPlaces = false;

  /// The search has got past listing. The numbers of a list that was stopped
  /// half way would be too small.
  bool _isListed = false;

  /// An earlier search on this visit has got so far.
  bool _wasListed = false;

  /// The phone is still naming its images, and nobody can say yet how many there
  /// are in all. After an earlier search that is known.
  bool get isCounting =>
      _progress?.stage == ScanStage.listing &&
      (_progress?.done == 0 || !wasHere && !_wasListed);

  /// While a search runs, only for the first card.
  Future<void> _readPlaces() async {
    if (_askedPlaces || !beforeFirstClean) return;
    _askedPlaces = true;
    try {
      final places = await readPlaces(_engine);
      // Erased in the meantime.
      if (!_askedPlaces) return;
      _places = places;
      _notify();
    } on Exception {
      // The card then does without.
    }
  }

  /// As they are now, after a clean too.
  Future<Map<MediaSource, Place>?> _placesNow() async {
    if (!_isListed) return null;
    try {
      return await readPlaces(_engine);
    } on Exception {
      return null;
    }
  }

  /// The screenshots that are on no shelf. Null until a search has finished,
  /// when there are none, and with an engine that does not know them.
  Screenshots? _screenshots;
  Screenshots? get screenshots => _screenshots;

  /// The posters whose day has passed. Null whenever [screenshots] would be.
  PosterSummary? _posters;
  PosterSummary? get posters => _posters;

  Future<PosterSummary?> _readPosters() async {
    if (isRunning || _progress?.stage != ScanStage.done) return null;
    if (_engine is! PosterApi) return null;
    try {
      final summary = await (_engine as PosterApi).posterSummary();
      return summary.count == 0 ? null : summary;
    } on Exception {
      // The shelves then do without.
      return null;
    }
  }

  /// Null until a search has finished, and with an engine that does not know
  /// them.
  OwnPhotos? _ownPhotos;
  OwnPhotos? get ownPhotos => _ownPhotos;

  /// Whether any was found so far.
  bool hasOwn({required bool alike}) => switch (_ownPhotos) {
    final own? => (alike ? own.alike.count : own.blurred.count) > 0,
    null => false,
  };

  StreamSubscription<OwnPhotosLook>? _ownLooking;
  OwnPhotosLook? _ownLook;

  /// How far the look at the person's own photos is. Null when it is over, and
  /// when it could not begin.
  OwnPhotosLook? get ownLook => switch (_ownLook) {
    final look? when _ownLooking != null && look.done < look.total => look,
    _ => null,
  };

  Future<OwnPhotos?> _readOwnPhotos() async {
    if (isRunning || _progress?.stage != ScanStage.done) return null;
    if (_engine is! OwnPhotosApi) return null;
    final api = _engine as OwnPhotosApi;
    try {
      return (
        alike: await api.alikeSummary(),
        blurred: await api.blurredSummary(),
      );
    } on Exception {
      // The shelves then do without.
      return null;
    }
  }

  /// News, tips and messages from chats that came more than a month ago (C51).
  /// Null whenever [screenshots] would be.
  NewsSummary? _newsTips;
  NewsSummary? get newsTips => _newsTips;

  Future<NewsSummary?> _readNewsTips() async {
    if (isRunning || _progress?.stage != ScanStage.done) return null;
    if (_engine is! NewsApi) return null;
    try {
      final summary = await (_engine as NewsApi).newsSummary();
      return summary.count == 0 ? null : summary;
    } on Exception {
      // The shelves then do without.
      return null;
    }
  }

  /// Once a search is over, and until all of them were seen. The engine makes
  /// room for the next search by itself.
  void _lookAtOwnPhotos() {
    if (_ownLooking != null || _ownPhotos == null) return;
    var isReading = false;
    _ownLooking = (_engine as OwnPhotosApi).lookAtOwnPhotos().listen(
      (look) async {
        _ownLook = look;
        if (isReading) return;
        isReading = true;
        final found = await _readOwnPhotos();
        isReading = false;
        if (_disposed || found == null) return;
        _ownPhotos = found;
        _notify();
      },
      // Those that were not seen are then not offered.
      onError: (Object _) {},
      onDone: () async {
        _ownLooking = null;
        final found = await _readOwnPhotos();
        if (_disposed || found == null) return;
        _ownPhotos = found;
        _notify();
      },
    );
  }

  void _stopOwnLook() {
    unawaited(_ownLooking?.cancel());
    _ownLooking = null;
    _ownLook = null;
    _ownPhotos = null;
  }

  Future<Screenshots?> _readScreenshots() async {
    if (isRunning || _progress?.stage != ScanStage.done) return null;
    if (_engine is! ScreenshotApi) return null;
    final api = _engine as ScreenshotApi;
    try {
      final summary = await api.screenshotSummary();
      if (summary.count == 0) return null;
      final oldest = await api.screenshots(limit: 1);
      if (oldest.isEmpty) return null;
      return (
        count: summary.count,
        bytes: summary.bytes,
        oldest: oldest.first.item.addedAt,
      );
    } on Exception {
      // The shelves then do without.
      return null;
    }
  }

  final Map<Shelf, _Pictures> _pictures = <Shelf, _Pictures>{};
  int _sincePictures = 0;
  bool _findingPictures = false;

  /// Up to four images of a shelf, while the scan runs the latest finds first.
  List<String> pictures(ShelfSummary shelf) =>
      (isRunning ? _pictures[shelf.shelf]?.ids : null) ?? shelf.coverIds;

  /// Puts new finds in front. The engine names only the most recent images of
  /// a shelf. It looks from new to old, so the latest find is often the oldest
  /// one, at the end of the shelf.
  Future<void> _renewPictures() async {
    if (!isRunning) {
      _pictures.clear();
      return;
    }
    if (_findingPictures) return;
    _findingPictures = true;
    final due = ++_sincePictures >= _picturesEvery;
    if (due) _sincePictures = 0;
    var changed = false;
    try {
      for (final s in _shelves) {
        final old = _pictures[s.shelf];
        if (old == null || s.count < old.count) {
          _pictures[s.shelf] = _Pictures(s.count, s.coverIds, s.coverIds);
          changed = true;
          continue;
        }
        final full = old.ids.length >= 4;
        if (s.count == old.count || full && !due) continue;
        var found = s.coverIds.where((id) => !old.covers.contains(id)).toList();
        if (found.isEmpty) {
          final last = await _engine.findings(
            s.shelf,
            offset: s.count - 1,
            limit: 1,
          );
          found = <String>[for (final f in last) f.item.id];
          // Started afresh in the meantime.
          if (_disposed || _pictures[s.shelf] != old) return;
        }
        _pictures[s.shelf] = _Pictures(
          s.count,
          s.coverIds,
          <String>{...found, ...old.ids}.take(4).toList(),
        );
        changed = true;
      }
    } on Exception {
      // The pictures stay as they are.
    } finally {
      _findingPictures = false;
      if (changed) _notify();
    }
  }

  /// The person was on another screen, where images may have been moved or
  /// brought back.
  Future<void> comeBack() {
    _pictures.clear();
    return refresh();
  }

  /// The shelves are on screen. Starts, unless the person had stopped the
  /// search. Then it waits for them to continue it.
  Future<void> open() async {
    if (isRunning || _isStopped) return;
    var stopped = false;
    try {
      stopped = await _notes.read(_stopNote) != null;
    } on Exception {
      // As if it was never written.
    }
    if (_disposed || isRunning) return;
    if (!stopped) return start();
    _isStopped = true;
    _isOutOfDate = true;
    _progress = const ScanProgress(
      stage: ScanStage.cancelled,
      done: 0,
      total: 0,
      foundCount: 0,
      foundBytes: 0,
    );
    if (_hasCleaned == null) unawaited(_readCleaned());
    _notify();
  }

  /// Starts, or continues a scan that was stopped.
  void start() {
    if (isRunning) return;
    unawaited(_stopLooking());
    if (_isStopped) unawaited(_writeStopped(stopped: false));
    _isStopped = false;
    _isOutOfDate = false;
    _again = false;
    _isStopping = false;
    _screenshots = null;
    _posters = null;
    _stopOwnLook();
    _newsTips = null;
    _ended = Completer<void>();
    _untilLess = Timer(firstWinWait, () {
      _lessIsEnough = true;
      _chooseFirst();
      _notify();
    });
    // More photos may have been shared since the last one.
    _askedPlaces = false;
    _isListed = false;
    if (_hasCleaned == null) unawaited(_readCleaned());
    // Not waited for: a phone that does not answer is searched all the same.
    unawaited(_behind.prepare().whenComplete(_notify));
    _running = _engine.scan().listen(
      _onProgress,
      onError: (Object _) => _onProgress(
        ScanProgress(
          stage: ScanStage.failed,
          done: _progress?.done ?? 0,
          total: _progress?.total ?? 0,
          foundCount: _progress?.foundCount ?? 0,
          foundBytes: _progress?.foundBytes ?? 0,
        ),
      ),
      onDone: _onEnd,
    );
    _notify();
  }

  /// The person shared more photos. Looks again, after the running scan if
  /// there is one, because that one may not know about them. After Stop it
  /// waits until they continue.
  void lookAgain() {
    if (isRunning) {
      _again = !_isStopping;
    } else if (!_isStopped) {
      start();
    }
  }

  Future<void> stop() async {
    if (!isRunning || _isStopping) return;
    _isStopped = true;
    final noted = _writeStopped(stopped: true);
    await _cancel();
    await noted;
  }

  Future<void> _cancel() async {
    if (!isRunning || _isStopping) return;
    _again = false;
    _isStopping = true;
    _notify();
    await _engine.cancelScan();
  }

  /// Erases what the engine has stored, as if the app had never looked.
  Future<void> erase() async {
    // A scan that still runs would write its results again.
    await _cancel();
    if (isRunning) await _ended?.future;
    await _stopLooking();
    await _engine.wipeAppData();
    if (_disposed) return;
    // Answers from before the erasing no longer count.
    _shown = ++_refreshes;
    if (_isStopped) await _writeStopped(stopped: false);
    _isStopped = false;
    _isOutOfDate = false;
    _progress = null;
    _hasCleaned = null;
    _askedTwice = false;
    _first = null;
    _look = null;
    _lessIsEnough = false;
    _places = null;
    _askedPlaces = false;
    _isListed = _wasListed = false;
    _screenshots = null;
    _posters = null;
    _stopOwnLook();
    _newsTips = null;
    _before = null;
    _last = null;
    _news = const <Shelf, int>{};
    _pictures.clear();
    _shelves = const <ShelfSummary>[];
    _notify();
  }

  Future<void> refresh() async {
    if (_isOutOfDate) return;
    final number = ++_refreshes;
    final found = await _engine.shelves();
    // Together with the shelves, so that nothing below moves later.
    final screenshots = await _readScreenshots();
    final posters = await _readPosters();
    final own = await _readOwnPhotos();
    final newsTips = await _readNewsTips();
    final places = isRunning ? null : await _placesNow();
    final news = await _readNews(found);
    // An older answer never replaces a newer one. A slow answer still counts,
    // or a slow phone would show no shelf until the end.
    if (_disposed || number < _shown) return;
    _shown = number;
    _shelves = _inOrder(found, news);
    // A search may have begun in the meantime.
    _screenshots = isRunning ? null : screenshots;
    _posters = isRunning ? null : posters;
    _ownPhotos = isRunning ? null : own;
    _newsTips = isRunning ? null : newsTips;
    if (!isRunning) {
      _places = places;
      _news = news;
    }
    _chooseFirst();
    _notify();
    unawaited(_renewPictures());
    _lookAtOwnPhotos();
  }

  List<ShelfSummary> _inOrder(List<ShelfSummary> found, Map<Shelf, int> news) {
    final before = <Shelf>[
      if (isRunning)
        for (final s in _shelves) s.shelf,
    ];
    int place(ShelfSummary s) {
      final old = before.indexOf(s.shelf);
      if (old >= 0) return old;
      if (s.shelf == Shelf.protected) return found.length + before.length;
      return before.length + found.indexOf(s);
    }

    // What came in leads for someone who comes back: first what is
    // ticked, then the rest, those with the most new ones first.
    int rank(ShelfSummary s) => (news[s.shelf] ?? 0) == 0
        ? 2
        : s.tickedCount > 0
        ? 0
        : 1;
    int compare(ShelfSummary a, ShelfSummary b) {
      if (!isRunning) {
        final ranks = rank(a).compareTo(rank(b));
        if (ranks != 0) return ranks;
        final fresh = (news[b.shelf] ?? 0).compareTo(news[a.shelf] ?? 0);
        if (fresh != 0) return fresh;
      }
      return place(a).compareTo(place(b));
    }

    final waits =
        isRunning &&
        !before.contains(Shelf.protected) &&
        found.every((s) => s.shelf == Shelf.protected);
    if (waits) return const <ShelfSummary>[];
    return found.toList()..sort(compare);
  }

  void _onProgress(ScanProgress value) {
    _progress = value;
    // Stop was tapped on the phone's notification after the app was closed, so
    // the phone's list has not been read again.
    if (value.stage == ScanStage.cancelled &&
        !_isStopping &&
        !_isListed &&
        _shelves.isEmpty) {
      _isOutOfDate = true;
    }
    // Complete once every image is listed.
    if (value.stage == ScanStage.copies ||
        value.stage == ScanStage.reading ||
        value.stage == ScanStage.done) {
      _isListed = _wasListed = true;
    }
    if (value.stage == ScanStage.copies || value.stage == ScanStage.reading) {
      unawaited(_readPlaces());
    }
    _notify();
    if (_untilRefresh != null || _isAsking) {
      _missedRefresh = true;
      return;
    }
    unawaited(_refreshInTurn());
    _untilRefresh = Timer(refreshEvery, () {
      _untilRefresh = null;
      if (_isAsking || !_missedRefresh) return;
      _missedRefresh = false;
      unawaited(_refreshInTurn());
    });
  }

  /// A slow phone can take many seconds for its first answer. Meanwhile the
  /// same question is not asked again and again.
  bool _isAsking = false;

  Future<void> _refreshInTurn() async {
    _isAsking = true;
    try {
      await refresh();
    } finally {
      _isAsking = false;
    }
    if (_disposed || !_missedRefresh || _untilRefresh != null) return;
    _missedRefresh = false;
    unawaited(_refreshInTurn());
  }

  void _onEnd() {
    if (_isStopping || _askedTwice || !sawNothing) return _onDone();
    _askedTwice = true;
    _untilAgain = Timer(emptyWait, () {
      _again = !_isStopping;
      _onDone();
    });
  }

  void _onDone() {
    _running = null;
    _untilLess?.cancel();
    // Stopped, but not in the app: the person tapped Stop on the phone's
    // notification, which means the same.
    if (!_isStopping && _progress?.stage == ScanStage.cancelled) {
      _isStopped = true;
      _again = false;
      unawaited(_writeStopped(stopped: true));
    }
    _isStopping = false;
    // Stop came too late: there is nothing left to continue.
    if (_isStopped && _progress?.stage == ScanStage.done) {
      _isStopped = false;
      unawaited(_writeStopped(stopped: false));
    }
    _ended?.complete();
    _untilRefresh?.cancel();
    _untilRefresh = null;
    _missedRefresh = false;
    if (_again) {
      start();
    } else {
      // Also when the shelves cannot be read, or everyone who listens would go
      // on thinking that the search still runs.
      unawaited(_showResult().whenComplete(_notify));
    }
  }

  Future<void> _showResult() async {
    if (_progress?.stage == ScanStage.done) await _noteVisit();
    await refresh();
    if (!isRunning && _progress?.stage == ScanStage.done) _lookCarefully();
  }

  StreamSubscription<CarefulLook>? _looking;

  /// Changes whenever that look has come further. It can move an image on Take
  /// a look to those with a person.
  final ValueNotifier<int> lookedCarefully = ValueNotifier<int>(0);

  /// Once a search is over, the images on Take a look get the careful look for
  /// people, so that "Tick all" is ready when the person opens that shelf (B75).
  /// Until the next search, and quietly: no screen shows how far it is.
  void _lookCarefully() {
    final engine = _engine;
    if (_disposed || _looking != null || engine is! CarefulLookApi) return;
    _looking = (engine as CarefulLookApi).lookCarefully().listen(
      (_) => lookedCarefully.value++,
      // The shelf asks again when it is opened.
      onError: (Object _) {},
      onDone: () {
        _looking = null;
        if (!_disposed) lookedCarefully.value++;
      },
    );
  }

  Future<void> _stopLooking() async {
    final looking = _looking;
    _looking = null;
    await looking?.cancel();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _untilRefresh?.cancel();
    _untilLess?.cancel();
    _untilAgain?.cancel();
    // Not cancelScan, which is the person's Stop. Without a listener the engine
    // stops as well, and the phone may finish the search while it charges.
    unawaited(_running?.cancel());
    unawaited(_ownLooking?.cancel());
    unawaited(_stopLooking());
    lookedCarefully.dispose();
    super.dispose();
  }
}

/// What a shelf shows while the scan runs.
@immutable
class _Pictures {
  const _Pictures(this.count, this.covers, this.ids);

  /// The shelf's count and covers when these pictures were chosen.
  final int count;
  final List<String> covers;
  final List<String> ids;
}
