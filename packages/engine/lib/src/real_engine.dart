import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:contracts/contracts.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:sqflite/sqflite.dart' as sqflite;

import 'alike/moment_taken.dart';
import 'alike/own_photo_findings.dart';
import 'alike/own_photo_look.dart';
import 'alike/own_photo_source.dart';
import 'alike/own_photo_store.dart';
import 'bin/bin.dart';
import 'bin/phone_bin.dart';
import 'exam/own_exam.dart';
import 'gallery/gallery_reader.dart';
import 'gallery/photo_access.dart';
import 'guards/safety_facts.dart';
import 'guards/safety_reader.dart';
import 'iphone/iphone_bin.dart';
import 'iphone/iphone_gallery.dart';
import 'iphone/iphone_images.dart';
import 'iphone/iphone_messages.g.dart';
import 'iphone/iphone_video_messages.g.dart';
import 'iphone/iphone_videos.dart';
import 'memories/own_photo_finder.dart';
import 'memories/own_photos.dart';
import 'messages.g.dart';
import 'reminders/real_reminders.dart';
import 'rules/decision_rules.dart';
import 'rules/load_rule_book.dart';
import 'rules/rule_book.dart';
import 'scan/behind_messages.g.dart';
import 'scan/careful_look.dart';
import 'scan/condition_messages.g.dart';
import 'scan/glimpses.dart';
import 'scan/later_search_messages.g.dart';
import 'scan/pace.dart';
import 'scan/patience.dart';
import 'scan/reading_order.dart';
import 'scan/scan_store.dart';
import 'scan/scan_times.dart';
import 'scan/second_readers.dart';
import 'scan/second_reading.dart';
import 'scan/staged_scan.dart';
import 'text/text_reader.dart';
import 'videos/phone_videos.dart';
import 'videos/video_findings.dart';
import 'videos/video_look.dart';
import 'videos/video_scan.dart';

/// The engine that works on the phone's own gallery.
class RealEngine
    implements
        BehindApi,
        CarefulLookApi,
        EngineApi,
        LookingApi,
        MemoryApi,
        OverviewApi,
        OwnPhotosApi,
        ScreenshotApi,
        PosterApi,
        NewsApi,
        SpaceApi,
        VideoApi,
        YearApi {
  /// [later] arranges that the phone finishes a search without the app. Only
  /// that search itself passes its own.
  RealEngine({
    LaterSearchApi? later,
    @visibleForTesting PhoneApi? phone,
    @visibleForTesting Gallery? gallery,
    @visibleForTesting ImageSource? images,
    @visibleForTesting ReadsAgain? readsAgain,
    @visibleForTesting PhoneBin? bin,
    @visibleForTesting PhoneVideos? videos,
    @visibleForTesting ImageSource? videoStills,
    @visibleForTesting OwnPhotoSource? ownPhotos,
    @visibleForTesting sqflite.DatabaseFactory? databases,
    @visibleForTesting RealReminders? reminders,
    @visibleForTesting ConditionApi? condition,
    @visibleForTesting BehindPhoneApi? behind,
    @visibleForTesting Duration askEvery = const Duration(seconds: 3),
    @visibleForTesting Duration ownPhotoWithin = const Duration(seconds: 10),
    @visibleForTesting Duration patienceStep = const Duration(seconds: 1),
    @visibleForTesting Future<RuleBook> Function() loadRules = loadRuleBook,
    @visibleForTesting DateTime Function() now = DateTime.now,
  }) : this._(
         phone ?? PhoneApi(),
         gallery,
         images,
         readsAgain,
         bin,
         videos,
         videoStills,
         ownPhotos,
         databases,
         reminders,
         loadRules,
         later ?? LaterSearchApi(),
         condition ?? ConditionApi(),
         behind ?? BehindPhoneApi(),
         askEvery,
         ownPhotoWithin,
         patienceStep,
         now,
       );

  RealEngine._(
    this._phone,
    Gallery? gallery,
    ImageSource? images,
    ReadsAgain? readsAgain,
    PhoneBin? bin,
    PhoneVideos? videos,
    ImageSource? videoStills,
    this._ownPhotos,
    this._databases,
    RealReminders? reminders,
    this._loadRules,
    this._later,
    this._condition,
    this._behind,
    this._askEvery,
    this._ownPhotoWithin,
    this._patienceStep,
    this._now,
  ) : _gallery =
          gallery ??
          (_isIphone
              ? IphoneGallery(_phone, IphoneApi())
              : GalleryReader(_phone)),
      _images =
          images ??
          (_isIphone ? IphoneImages(IphoneApi()) : _PhoneImages(_phone)),
      // C43: only with the phone's own images, never with those of a test.
      _readsAgain =
          readsAgain ?? (images == null ? readsAgainOnThisPhone() : null),
      _phoneBin = bin ?? (_isIphone ? IphoneBin(IphoneApi()) : AndroidBin()),
      _videos =
          videos ??
          (_isIphone
              ? IphoneVideos(_phone, IphoneApi(), IphoneVideoApi())
              : AndroidVideos()),
      // Never those of a test that knows nothing about them.
      _videoStills =
          videoStills ??
          (images != null || videos != null
              ? null
              : _isIphone
              ? IphoneImages(IphoneApi())
              : _PhoneImages(_phone, 'video')),
      _reminders = reminders ?? RealReminders(phone: _phone);

  static bool get _isIphone => defaultTargetPlatform == TargetPlatform.iOS;

  final PhoneApi _phone;
  final DateTime Function() _now;
  final Gallery _gallery;
  final ImageSource _images;
  final ReadsAgain? _readsAgain;
  final PhoneBin _phoneBin;
  final PhoneVideos _videos;

  /// Opens still pictures of videos, by [stillOf].
  final ImageSource? _videoStills;

  /// Null when [_images] has to do.
  final OwnPhotoSource? _ownPhotos;
  final sqflite.DatabaseFactory? _databases;
  final RealReminders _reminders;
  final Future<RuleBook> Function() _loadRules;
  final LaterSearchApi _later;
  final ConditionApi _condition;
  final BehindPhoneApi _behind;
  final Duration _askEvery;

  /// How [Patience] counts.
  final Duration _patienceStep;
  late final Bin _bin = Bin(
    phone: _phoneBin,
    store: _store,
    seesEverything: _seesEverything,
  );

  final TextReader _text = TextReader();

  Future<ScanStore>? _opened;
  StagedScan? _scan;

  /// This engine finishes a search without the app.
  bool _isAlone = false;

  /// The person has tapped Stop while this engine was alone.
  Future<void>? _stoppedForGood;

  /// The notification of a search behind other apps has its words.
  bool _isNamed = false;
  ScanTimes _times = ScanTimes();
  VideoScan? _videoScan;

  /// How many searches for images are at work. An earlier one can still be
  /// ending when the next begins.
  int _searches = 0;

  /// Android can take back the videos and leave us the photos. A video in the
  /// bin that we cannot see is then not gone.
  Future<bool> _seesEverything() async =>
      await access() == PhotoAccess.full &&
      (!await (await _store()).videos.anyInBin() ||
          await videoAccess() == PhotoAccess.full);

  sqflite.DatabaseFactory get _factory => _databases ?? sqflite.databaseFactory;

  Future<String> _databasePath() async =>
      '${await _phone.privateFolder()}/scan.db';

  Future<ScanStore> _store() {
    final opened = _opened;
    if (opened != null) return opened;
    final opening = _open();
    _opened = opening;
    // Let the next call try again.
    opening.then<void>(
      (_) {},
      onError: (_) {
        if (identical(_opened, opening)) _opened = null;
      },
    );
    return opening;
  }

  /// Reads from the store. When the person erases everything in the middle of it,
  /// asks the new, empty one: the old one closes under the question.
  ///
  /// Without a search, what an update has left to judge is judged first. A search
  /// does that itself, and shows how far it is.
  Future<T> _read<T>(Future<T> Function(ScanStore store) question) async {
    while (true) {
      final asked = _store();
      final store = await asked;
      try {
        while (_scan == null && await store.judgeMore()) {}
        return await question(store);
      } on sqflite.DatabaseException {
        if (identical(asked, _opened)) rethrow;
      }
    }
  }

  Future<ScanStore> _open() async {
    // A search without the app must have let go of the database.
    await _later.takeTurn();
    return ScanStore.open(
      _factory,
      await _databasePath(),
      DecisionRules(await _loadRules()),
      now: _now,
    );
  }

  /// Phone model and system version, for the lab app and `docs/BENCH.md`.
  /// Not part of the contract.
  Future<String> describePhone() async {
    final info = await _phone.deviceInfo();
    return '${info.model}, ${info.systemVersion}';
  }

  /// The words on the image at a `content://` or `file://` address, for the lab
  /// app. Null when it cannot be opened. Android only. Not part of the contract.
  Future<String?> readText(String address) async =>
      (await _text.read(address))?.text;

  /// Whether writing is on it that the reader does not know. As [readText].
  Future<bool> seesUnreadWriting(String address) async =>
      (await _text.read(address))?.seesUnread ?? false;

  /// What the latest scan spent its time on, for the lab app and
  /// `docs/BENCH.md`. Not part of the contract.
  Map<String, ({int count, Duration time})> get scanTimes => _times.byLabel;

  /// When each of these was done first and last, for the lab app. Not part of
  /// the contract.
  Map<String, ({Duration first, Duration last})> get scanMoments =>
      _times.endsByLabel;

  /// Why images were not ticked, as a table for the lab app and
  /// `docs/BENCH.md`. Numbers only, no word or name of any image. Not part of
  /// the contract.
  Future<String> explainTicks() async => (await _store()).explainTicks();

  /// The owner's own exam, for the lab app. Its search reads and decides as
  /// [scan] does, but keeps its results apart, and the phone never goes on with
  /// it or shows a notice about it. Not part of the contract.
  late final OwnExam ownExam = OwnExam(
    gallery: _gallery,
    newScan: (gallery) => _scanOf(gallery, ScanTimes()),
    openStore: (path) async =>
        ScanStore.open(_factory, path, DecisionRules(await _loadRules())),
    databases: () => _factory,
    folder: _phone.privateFolder,
  );

  /// How hard the latest scan works the phone, or why it rests, for the lab app.
  /// Not part of the contract.
  Pace get pace => _scan?.pace.latest ?? Pace.full;

  /// Reads the same chat images with one, two and three readers at once, to see
  /// for the lab app what this phone gains. Gives the milliseconds per image.
  /// Android only. Not part of the contract.
  Future<Map<int, double>> compareReaders({int images = 40}) async {
    final ids = await chatImageIds(images);
    final result = <int, double>{};
    if (ids.isEmpty) return result;
    for (final readers in const <int>[1, 2, 3]) {
      // Loads the models, which must not count.
      await Future.wait(<Future<void>>[
        for (var reader = 0; reader < readers; reader++)
          _text.read(_PhoneImages._address(ids.first), reader: reader),
      ]);
      var next = 0;
      Future<void> read(int reader) async {
        while (next < ids.length) {
          final address = _PhoneImages._address(ids[next++]);
          await _text.read(address, reader: reader);
        }
      }

      final clock = Stopwatch()..start();
      await Future.wait(<Future<void>>[
        for (var reader = 0; reader < readers; reader++) read(reader),
      ]);
      result[readers] = clock.elapsedMicroseconds / 1000 / ids.length;
    }
    return result;
  }

  /// How many images came from each place, for the lab app. Adds up as it reads.
  /// Not part of the contract.
  Stream<Map<MediaSource, int>> countBySource() async* {
    final counts = <MediaSource, int>{};
    await for (final page in _gallery.pages()) {
      for (final image in page) {
        counts.update(image.item.source, (n) => n + 1, ifAbsent: () => 1);
      }
      yield Map.of(counts);
    }
  }

  /// The newest images from chat apps, to try the bin on many at once in the
  /// lab app. Not part of the contract.
  Future<List<String>> chatImageIds(int limit) async {
    final ids = <String>[];
    await for (final page in _gallery.pages()) {
      for (final MediaItem(:id, :source) in page.map((image) => image.item)) {
        if (ReadingOrder.chats.contains(source)) ids.add(id);
        if (ids.length == limit) return ids;
      }
    }
    return ids;
  }

  /// Brings back everything that we moved, for the lab app. Not part of the
  /// contract.
  Future<BinResult> restoreAll() async => _bin.bringBack(<String>[
    for (final note in await (await _store()).binNotes()) note.file.id,
  ]);

  @override
  Future<void> openSystemSettings() => _phone.openSystemSettings();

  @override
  Future<PhotoAccess> access() async {
    final access = photoAccessFrom(await _phone.permissionFacts());
    // The app asks this when the person taps Start. They now read the question
    // about photos and answer it.
    if (access == PhotoAccess.notAsked) unawaited(_getReady());
    return access;
  }

  @override
  Future<PhotoAccess> requestAccess() async {
    unawaited(_getReady());
    return photoAccessFrom(await _phone.requestPermission());
  }

  bool _isReady = false;

  /// Loads what the first search would otherwise wait for: our notes, the rules
  /// and the models. Looks at no image of the person's. When it does not work,
  /// the search does it, and says what is wrong.
  Future<void> _getReady() async {
    if (_isReady) return;
    _isReady = true;
    final images = _images;
    try {
      await Future.wait(<Future<void>>[
        _store(),
        if (images is LoadsModels) (images as LoadsModels).warmUp(),
      ]);
    } catch (_) {
      // See above.
    }
  }

  @override
  Stream<ScanProgress> scan({bool fresh = false}) async* {
    final scan = _newScan();
    if (!canReadWith(await access())) {
      yield const ScanProgress(
        stage: ScanStage.failed,
        done: 0,
        total: 0,
        foundCount: 0,
        foundBytes: 0,
      );
      return;
    }
    // Stop in the notification, when the app was closed. The app takes this for
    // the person's Stop, and searches when they tap to go on.
    if (await _reminders.hearOfStop() && !fresh) {
      if (identical(_scan, scan)) _scan = null;
      yield const ScanProgress(
        stage: ScanStage.cancelled,
        done: 0,
        total: 0,
        foundCount: 0,
        foundBytes: 0,
      );
      return;
    }
    // Whoever stopped this scan, or started another, has told the phone.
    if (identical(_scan, scan)) await _later.searchIs(SearchState.running);
    // Before the first word of the search: whoever hears it may at once ask to be
    // told when it is done.
    if (identical(_scan, scan)) await _reminders.searchBegins(fresh: fresh);
    var state = SearchState.unfinished;
    _searches++;
    try {
      final run = scan.run(() async {
        // Images may have come back from the bin in another app.
        await _bin.settle();
        return _store();
      }, fresh: fresh);
      await for (final now in run) {
        if (now.stage == ScanStage.done) {
          state = SearchState.over;
          // Before the listener hears of it, and asks whether a notice waits.
          await _reminders.searchDone(_pickedCount);
        }
        _tellBehind(now);
        yield now;
      }
    } finally {
      _searches--;
      _glimpses.end(scan);
      if (identical(_scan, scan)) await _later.searchIs(state);
      // Again, because Stop may have come while the start was being noted.
      if (_scan == null) await _reminders.searchStopped();
    }
  }

  Future<int> _pickedCount() async =>
      (await shelves()).fold<int>(0, (sum, shelf) => sum + shelf.tickedCount);

  StagedScan _newScan() {
    // Only one at a time. The earlier one says that it was cancelled.
    _scan?.stop();
    late final StagedScan scan;
    scan = _scanOf(
      _gallery,
      _times = ScanTimes(),
      onOpening: _glimpses.opens,
      onListed: (page) => _glimpses.add(scan, page),
    );
    return _scan = scan;
  }

  StagedScan _scanOf(
    Gallery gallery,
    ScanTimes times, {
    void Function(String id)? onOpening,
    void Function(List<GalleryImage> page)? onListed,
  }) => StagedScan(
    gallery: gallery,
    images: _images,
    canRead: () async => canReadWith(await access()),
    times: times,
    pace: PaceKeeper(_condition, isIphone: _isIphone, every: _askEvery),
    patience: Patience(step: _patienceStep),
    onOpening: onOpening,
    onListed: onListed,
    readsAgain: _readsAgain,
  );

  final Glimpses _glimpses = Glimpses();

  @override
  Stream<String> get lookingAt => _glimpses.stream;

  CarefulLooker? _looker;

  @override
  Stream<CarefulLook> lookCarefully() {
    var looker = _looker;
    if (looker == null || looker.isOver) {
      looker = _looker = CarefulLooker(
        // Without a search, what an update has left to judge is judged first.
        store: () => _read((store) async => store),
        images: _images,
        canRead: () async => canReadWith(await access()),
        pace: PaceKeeper(_condition, isIphone: _isIphone, every: _askEvery),
        patience: Patience(step: _patienceStep),
      );
    }
    return looker.listen();
  }

  OwnPhotoLooker? _ownLooker;

  /// Null only for the images of a test that knows nothing about these.
  OwnPhotoSource? get _ownSource => switch (_images) {
    _ when _ownPhotos != null => _ownPhotos,
    final GivesPreviews images => PhoneOwnPhotos(images),
    _ => null,
  };

  @override
  Stream<OwnPhotosLook> lookAtOwnPhotos() async* {
    final source = _ownSource;
    if (source == null || !canReadWith(await access())) return;
    var looker = _ownLooker;
    if (looker == null || looker.isOver) {
      looker = _ownLooker = OwnPhotoLooker(
        store: () => _read((store) async => store.ownShots),
        photos: source,
        rules: () async => (await _store()).rules,
        isIphone: _isIphone,
        canRead: () async => canReadWith(await access()),
        seesEverything: () async => await access() == PhotoAccess.full,
        mustWait: () => _searches > 0,
        wait: _askEvery,
        pace: PaceKeeper(_condition, isIphone: _isIphone, every: _askEvery),
        patience: Patience(step: _patienceStep),
      );
    }
    yield* looker.listen();
  }

  Future<List<OwnPhotoFacts>> _ownPhotosFound() => _read(
    (store) => store.ownShots.all(isIphone: _isIphone, onlyFound: true),
  );

  /// As [_upToDate], for the photos that are [shown] on one page.
  Future<List<OwnPhotoFacts>> _ownPhotosNow(
    int limit,
    bool Function(OwnPhotoFacts photo) shown,
  ) async {
    final found = await _ownPhotosFound();
    if (limit < _all) return found;
    final hasChanged = await _bin.hearOf(<String>{
      for (final photo in found)
        if (shown(photo)) photo.item.id,
    });
    return hasChanged ? _ownPhotosFound() : found;
  }

  @override
  Future<AlikeSummary> alikeSummary() async {
    final groups = alikeGroups(await _ownPhotosFound());
    final others = <OwnShot>[
      for (final group in groups) ...group.shots.skip(1),
    ];
    return AlikeSummary(
      groups: groups.length,
      count: others.length,
      bytes: _bytesOf(others),
    );
  }

  static int _bytesOf(List<OwnShot> shots) =>
      shots.fold(0, (sum, shot) => sum + shot.finding.item.bytes);

  @override
  Future<List<AlikeGroup>> alikePhotos({
    int offset = 0,
    int limit = 60,
  }) async =>
      alikeGroups(await _ownPhotosNow(limit, (photo) => photo.moment != null))
          .skip(offset)
          .take(limit)
          .toList();

  @override
  Future<BlurredSummary> blurredSummary() async {
    final poor = poorPhotos(await _ownPhotosFound());
    return BlurredSummary(count: poor.length, bytes: _bytesOf(poor));
  }

  @override
  Future<List<OwnShot>> blurredPhotos({
    int offset = 0,
    int limit = 120,
  }) async => poorPhotos(
    await _ownPhotosNow(limit, (photo) => photo.moment == null),
    inBin: await _takenInBin(),
  ).skip(offset).take(limit).toList();

  /// When the camera photos in the phone's bin were taken. Leaves out those that
  /// we moved ourselves, because of them we know whether they had others beside
  /// them. Null when the phone does not say.
  Future<List<MomentTaken>?> _takenInBin() async {
    final List<PhotoInside> inside;
    try {
      inside = await _phoneBin.cameraPhotosInside();
    } on PlatformException {
      return null;
    }
    if (inside.isEmpty) return const <MomentTaken>[];
    final ours = <String>{
      for (final note in await _read((store) => store.binNotes()))
        if (note.moved) note.file.id,
    };
    return <MomentTaken>[
      for (final photo in inside)
        if (!ours.contains(photo.id))
          ?momentTaken(
            name: photo.name,
            addedAt: photo.addedAt,
            // Going into the bin may count as a change.
            changedAt: photo.addedAt,
            isCrowded: false,
          ),
    ];
  }

  /// The app waits for the search without it, and the phone ends that one by
  /// force when it takes too long (`LONGEST_WAIT` in `ClosedSearch.kt`). The
  /// database must be closed before: a change to it that is under way at that
  /// moment never ends, and the app would wait for it for good.
  static const Duration _untilLetGo = Duration(seconds: 2);

  /// Goes on with a search that the person has started, while the app is
  /// closed. It never asks for anything. Closes the database at the end, so the
  /// engine is of no use afterwards. Not part of the contract.
  Future<SearchState> finishSearch() async {
    _isAlone = true;
    final scan = _newScan();
    // The app's next search plans this again, once we may see the photos.
    if (!canReadWith(await access())) return SearchState.over;
    // Our notes about the bin stay as they are: the phone's question about it
    // can still be open, although the app was closed.
    var isDone = false;
    var isLate = false;
    Future<void> search() async {
      await for (final now in scan.run(_store, fresh: false)) {
        isDone = now.stage == ScanStage.done;
        _tellBehind(now);
      }
    }

    // A slow phone can need longer than that for the images that are open. The
    // next search opens them again.
    await Future.any(<Future<void>>[
      search(),
      scan.pace.stopped.then(
        (_) => Future<void>.delayed(_untilLetGo, () => isLate = true),
      ),
    ]);
    if (isDone) await _reminders.searchDone(_pickedCount);
    try {
      final store = await _opened;
      // Those images did nothing wrong.
      if (isLate) await store?.giveBackTries();
      await store?.close();
    } catch (_) {
      // It could not be opened, so there is nothing to close.
    }
    // The phone closes this engine right after the answer.
    await _stoppedForGood;
    // Stop came too late: there is nothing left to go on with.
    if (isDone) await _reminders.hearOfStop();
    return isDone || _stoppedForGood != null
        ? SearchState.over
        : SearchState.unfinished;
  }

  @override
  Future<void> cancelScan() async {
    _videoScan?.stop();
    await _stopScan();
  }

  /// The phone does not go on with it either.
  Future<void> _stopScan() async {
    _scan?.stop();
    _scan = null;
    await _later.searchIs(SearchState.over);
    // Without the app it is the phone that stops the search, not the person.
    if (!_isAlone) await _reminders.searchStopped();
  }

  /// Only Android can do that so far. For the iPhone see A43 in the log of
  /// `docs/TRACK_A.md`.
  @override
  Future<bool> goesOnBehind() async =>
      !_isIphone && await _behind.goesOnBehind();

  @override
  Future<void> nameSearchBehind({
    required String channelName,
    required String title,
    required String stop,
  }) async {
    if (_isIphone) return;
    listenToStopButton();
    // Before the first wait, because a search may follow at once.
    _isNamed = true;
    await _behind.nameSearchBehind(channelName, title, stop);
  }

  /// For the search without the app, which gets no words of its own. Not part
  /// of the contract.
  void listenToStopButton() => StopButtonApi.setUp(_StopButton(this));

  /// Stop in the notification. Unlike [cancelScan] it leaves a look at the
  /// videos alone, because the notification is not about them.
  Future<void> _stopTapped() {
    if (!_isAlone) return _stopScan();
    return _stoppedForGood ??= () async {
      _scan?.stop();
      await _reminders.stoppedWithoutApp();
      await _reminders.searchStopped();
    }();
  }

  /// Nobody waits for this, and the search goes on when it does not work.
  void _tellBehind(ScanProgress now) {
    if (_isIphone || !_isNamed && !_isAlone || now.isFinished) return;
    final isKnown = now.stage == ScanStage.reading;
    unawaited(
      _behind
          .searchIsAt(
            isKnown ? now.done : 0,
            isKnown ? now.total : 0,
            now.rest != null,
          )
          .onError<PlatformException>((_, _) {}),
    );
  }

  @override
  Future<PhotoAccess> videoAccess() => _videos.access();

  @override
  Future<PhotoAccess> requestVideoAccess() => _videos.requestAccess();

  @override
  Stream<ScanProgress> scanVideos() async* {
    // Only one at a time. The earlier one says that it was cancelled.
    _videoScan?.stop();
    final patience = Patience(step: _patienceStep);
    final stills = _videoStills;
    final scan = _videoScan = VideoScan(
      _videos,
      patience,
      look: stills == null
          ? null
          : () async => VideoLook(stills, (await _store()).rules, patience),
      pace: PaceKeeper(_condition, isIphone: _isIphone, every: _askEvery),
      mustWait: () => _searches > 0,
      wait: _askEvery,
    );
    if (!canReadWith(await videoAccess())) {
      yield const ScanProgress(
        stage: ScanStage.failed,
        done: 0,
        total: 0,
        foundCount: 0,
        foundBytes: 0,
      );
      return;
    }
    yield* scan.run(() async {
      // Videos may have come back from the bin in another app.
      await _bin.settle();
      return (await _store()).videos;
    });
  }

  Future<List<Finding>> _videoFindings() async =>
      videoFindings(await _read((store) => store.videos.all()));

  @override
  Future<VideoSummary> videoSummary() async {
    final all = await _videoFindings();
    final ticked = all.where((f) => f.tickedInAdvance).toList();
    int sum(List<Finding> found) => found.fold(0, (n, f) => n + f.item.bytes);
    return VideoSummary(
      count: all.length,
      bytes: sum(all),
      tickedCount: ticked.length,
      tickedBytes: sum(ticked),
    );
  }

  @override
  Future<List<Finding>> videos({int offset = 0, int limit = 120}) => _upToDate(
    limit,
    () async => (await _videoFindings()).skip(offset).take(limit).toList(),
  );

  @override
  Future<Map<MediaSource, int>> imagesBySource() async => <MediaSource, int>{
    for (final MapEntry(:key, :value) in (await spaceBySource()).entries)
      key: value.count,
  };

  /// Before iOS 27 the list of an iPhone has no sizes. A place then has 0 bytes
  /// until the size of every image in it is known, because a sum of some of
  /// them would look like the whole.
  @override
  Future<Map<MediaSource, PlaceSummary>> spaceBySource() async =>
      <MediaSource, PlaceSummary>{
        for (final MapEntry(:key, value: (:space, :unsized)) in (await _read(
          (store) => store.spaceBySource(),
        )).entries)
          key: _isIphone && unsized > 0
              ? PlaceSummary(count: space.count, bytes: 0)
              : space,
      };

  @override
  Future<YearInForwards?> year(int year) => _read((store) => store.year(year));

  /// The app asks when a shelf is opened, so nobody waits for the answer. After
  /// this time the person has mostly looked through the shelf.
  final Duration _ownPhotoWithin;

  /// Ends the look for an own photo that is going on. It answers at once with
  /// what it has.
  void Function()? _endOwnPhoto;

  /// Opens a few photos, and only when it is asked. Null as well when there was
  /// not enough time. `addedAt` of the photo is the day it was taken.
  ///
  /// Only one at a time: the next call ends the one before, and so does a move
  /// to the bin.
  @override
  Future<MediaItem?> ownPhoto(
    DateTime day, {
    Set<String> without = const <String>{},
  }) async {
    OwnPhotoFinder? finder;
    final over = Completer<MediaItem?>();
    void end() {
      if (!over.isCompleted) over.complete(finder?.stop());
    }

    Future<MediaItem?> find() async {
      final store = await _store();
      final photos = photosToOpen(<CameraPhoto>[
        for (final photo in await store.ownPhotos(day, listKnowsDay: _isIphone))
          if (!without.contains(photo.item.id)) photo,
      ], OwnPhotoFinder.most);
      if (photos.isEmpty || over.isCompleted) return null;
      // One may have left the gallery since the search, or gone to the bin in
      // another app. And a phone can number its images anew.
      final now = <String, FileInBin>{
        for (final file in await _phoneBin.look(<String>[
          for (final photo in photos) photo.item.id,
        ]))
          file.id: file,
      };
      if (over.isCompleted) return null;
      finder = OwnPhotoFinder(
        _images,
        store.rules,
        // The rest is for the words on the last ones.
        openFor: _ownPhotoWithin * 0.7,
      );
      return finder!.find(<CameraPhoto>[
        for (final photo in photos)
          if (now[photo.item.id]
              case (:final name, :final inBin, id: _, bytes: _)
              when !inBin && name == photo.name)
            photo,
      ]);
    }

    _endOwnPhoto?.call();
    _endOwnPhoto = end;
    final timer = Timer(_ownPhotoWithin, end);
    try {
      return await Future.any(<Future<MediaItem?>>[find(), over.future]);
    } finally {
      timer.cancel();
      if (_endOwnPhoto == end) _endOwnPhoto = null;
    }
  }

  @override
  Future<ScreenshotSummary> screenshotSummary() =>
      _read((store) => store.screenshotSummary());

  @override
  Future<List<Finding>> screenshots({int offset = 0, int limit = 120}) =>
      _upToDate(
        limit,
        () => _read((store) => store.screenshots(offset: offset, limit: limit)),
      );

  @override
  Future<PosterSummary> posterSummary() =>
      _read((store) => store.posterSummary());

  @override
  Future<List<Finding>> posters({int offset = 0, int limit = 120}) => _upToDate(
    limit,
    () => _read((store) => store.posters(offset: offset, limit: limit)),
  );

  @override
  Future<NewsSummary> newsSummary() => _read((store) => store.newsSummary());

  @override
  Future<List<Finding>> news({int offset = 0, int limit = 120}) => _upToDate(
    limit,
    () => _read((store) => store.news(offset: offset, limit: limit)),
  );

  /// Why this image is no news, tip or message, for the lab app. Not part of
  /// the contract.
  Future<String?> explainNews(String id) async =>
      (await _store()).explainNews(id);

  /// Why this image is no poster, for the lab app. Not part of the contract.
  Future<String?> explainPoster(String id) async =>
      (await _store()).explainPoster(id);

  /// How many videos came from chats and how large they are, for the speed run.
  /// Lists them, and never asks for anything. Null when we may not see every
  /// video. Not part of the contract.
  Future<PlaceSummary?> chatVideos() async {
    if (await videoAccess() != PhotoAccess.full) return null;
    await for (final now in scanVideos()) {
      if (now.stage == ScanStage.failed) return null;
      // Only the list matters here, not which ones are copies.
      if (now.stage != ScanStage.listing) break;
    }
    final sizes = <int>[
      for (final video in await (await _store()).videos.all())
        if (ReadingOrder.chats.contains(video.item.source)) video.item.bytes,
    ];
    return PlaceSummary(
      count: sizes.length,
      bytes: sizes.fold(0, (sum, bytes) => sum + bytes),
    );
  }

  @override
  Future<List<ShelfSummary>> shelves() => _read((store) => store.shelves());

  @override
  Future<List<FestivalSummary>> festivals() =>
      _read((store) => store.festivals());

  @override
  Future<List<Finding>> findings(
    Shelf shelf, {
    int offset = 0,
    int limit = 120,
    String? festivalKey,
  }) => _upToDate(
    limit,
    () => _read(
      (store) => store.findings(
        shelf,
        offset: offset,
        limit: limit,
        festivalKey: festivalKey,
      ),
    ),
  );

  /// Whoever asks for more than this wants all there is. The app does so just
  /// before each move, to see which ticks still hold.
  static const int _all = 1000000;

  /// What [read] finds. When all is asked for, the phone first says what has
  /// become of it in other apps since the last search, also of the copies that
  /// stay.
  Future<List<Finding>> _upToDate(
    int limit,
    Future<List<Finding>> Function() read,
  ) async {
    final found = await read();
    if (limit < _all || found.isEmpty) return found;
    final hasChanged = await _bin.hearOf(<String>{
      for (final Finding(:item, :copyGroup) in found) ...{item.id, ?copyGroup},
    });
    return hasChanged ? read() : found;
  }

  @override
  Future<Uint8List?> thumbnail(String id, {int size = 256}) async {
    final image = await _images.thumbnail(id, size);
    // On an iPhone, one call answers for both.
    if (image != null || _isIphone) return image;
    return _videos.thumbnail(id, size);
  }

  @override
  Future<BinResult> moveToBin(List<String> ids) async {
    // The phone has something better to do now.
    _endOwnPhoto?.call();
    final result = await _bin.moveIn(ids);
    if (result.changedIds.isNotEmpty) await _reminders.cleaned();
    return result;
  }

  @override
  Future<BinResult> restoreFromBin(List<String> ids) => _bin.bringBack(ids);

  @override
  Future<BinState> binState() => _bin.state();

  @override
  Future<BinResult> emptyBin() => _bin.empty();

  @override
  Future<void> keep(List<String> ids) async => (await _store()).keep(ids);

  @override
  Future<void> wipeAppData() {
    _looker?.stop();
    _ownLooker?.stop();
    _videoScan?.stop();
    final stopped = _stopScan();
    final before = _opened;
    // Whoever asks for the store meanwhile waits for the new, empty one.
    final after = _opened = () async {
      try {
        await (await before)?.close();
      } catch (_) {
        // It could not be opened, so there is nothing to close.
      }
      await stopped;
      await _later.takeTurn();
      await _factory.deleteDatabase(await _databasePath());
      await _reminders.wipe();
      return _open();
    }();
    return after.then<void>(
      (_) {},
      onError: (Object error, StackTrace stack) {
        if (identical(_opened, after)) _opened = null;
        Error.throwWithStackTrace(error, stack);
      },
    );
  }
}

final class _StopButton implements StopButtonApi {
  _StopButton(this._engine);

  final RealEngine _engine;

  @override
  void stopTapped() => _engine._stopTapped();
}

/// Opens images on an Android phone.
final class _PhoneImages implements GivesPreviews, LoadsModels {
  _PhoneImages(this._phone, [this._collection = 'images']);

  final PhoneApi _phone;

  /// `images`, or `video` for still pictures of videos.
  final String _collection;
  final SafetyReader _safety = SafetyReader();
  final TextReader _text = TextReader();

  static String _address(String id, [String collection = 'images']) =>
      'content://media/external/$collection/media/$id';

  @override
  Future<String?> contentKey(String id) async {
    final key = await _phone.contentKey(int.parse(id));
    return key == null ? null : base64Encode(key);
  }

  @override
  Future<Uint8List?> thumbnail(String id, int size) async {
    final number = int.tryParse(id);
    return number == null ? null : _phone.thumbnail(number, size);
  }

  @override
  Future<OpenedImage?> open(String id) async {
    final row = await _safety.read(_address(id, _collection));
    return row == null ? null : OpenedImage(row: row);
  }

  @override
  Future<ReadWords?> words(
    String id, {
    double top = 0,
    double bottom = 1,
  }) async {
    final found = await _text.read(
      _address(id, _collection),
      top: top,
      bottom: bottom,
    );
    return found == null
        ? null
        : (text: found.text, seesUnread: found.seesUnread);
  }

  @override
  Future<CloserLook?> lookCloser(String id) =>
      _safety.lookCloser(_address(id, _collection));

  @override
  Future<CloserLook?> lookAtPoor(String id) =>
      _safety.lookAtPoor(_address(id, _collection));

  @override
  Future<PhotoPixels?> preview(String id, int side) async {
    final row = await _safety.readPreview(_address(id, _collection), side);
    return row == null
        ? null
        : (
            rgba: row.previewRgba,
            width: row.previewWidth,
            height: row.previewHeight,
          );
  }

  /// With a drawn picture that has a line in each of the two scripts, because
  /// the reader loads its second half only when it sees writing.
  @override
  Future<void> warmUp() async {
    final drawn = await rootBundle.load('packages/engine/assets/warm_up.png');
    final file = File('${await _phone.privateFolder()}/warm_up.png');
    await file.writeAsBytes(Uint8List.sublistView(drawn));
    try {
      final address = '${file.uri}';
      await Future.wait(<Future<void>>[
        _text.read(address),
        _safety.warmUp(address),
      ]);
    } finally {
      await file.delete();
    }
  }
}
