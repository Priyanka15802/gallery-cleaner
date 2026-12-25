import 'dart:async';
import 'dart:convert';

import 'package:contracts/contracts.dart';
import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart' as sqflite;

import 'bin/bin.dart';
import 'bin/phone_bin.dart';
import 'gallery/gallery_reader.dart';
import 'gallery/photo_access.dart';
import 'guards/safety_reader.dart';
import 'iphone/iphone_bin.dart';
import 'iphone/iphone_gallery.dart';
import 'iphone/iphone_images.dart';
import 'iphone/iphone_messages.g.dart';
import 'messages.g.dart';
import 'reminders/real_reminders.dart';
import 'rules/decision_rules.dart';
import 'rules/load_rule_book.dart';
import 'rules/rule_book.dart';
import 'scan/scan_store.dart';
import 'scan/scan_times.dart';
import 'scan/staged_scan.dart';
import 'text/text_reader.dart';
import 'videos/phone_videos.dart';
import 'videos/video_findings.dart';
import 'videos/video_scan.dart';

/// The engine that works on the phone's own gallery.
class RealEngine implements EngineApi {
  RealEngine({
    @visibleForTesting PhoneApi? phone,
    @visibleForTesting Gallery? gallery,
    @visibleForTesting ImageSource? images,
    @visibleForTesting PhoneBin? bin,
    @visibleForTesting PhoneVideos? videos,
    @visibleForTesting sqflite.DatabaseFactory? databases,
    @visibleForTesting RealReminders? reminders,
    @visibleForTesting Future<RuleBook> Function() loadRules = loadRuleBook,
  }) : this._(
         phone ?? PhoneApi(),
         gallery,
         images,
         bin,
         videos,
         databases,
         reminders,
         loadRules,
       );

  RealEngine._(
    this._phone,
    Gallery? gallery,
    ImageSource? images,
    PhoneBin? bin,
    PhoneVideos? videos,
    this._databases,
    RealReminders? reminders,
    this._loadRules,
  ) : _gallery =
          gallery ??
          (_isIphone
              ? IphoneGallery(_phone, IphoneApi())
              : GalleryReader(_phone)),
      _images =
          images ??
          (_isIphone ? IphoneImages(IphoneApi()) : _PhoneImages(_phone)),
      _phoneBin = bin ?? (_isIphone ? IphoneBin(IphoneApi()) : AndroidBin()),
      _givenVideos = videos,
      _reminders = reminders ?? RealReminders(phone: _phone);

  static bool get _isIphone => defaultTargetPlatform == TargetPlatform.iOS;

  final PhoneApi _phone;
  final Gallery _gallery;
  final ImageSource _images;
  final PhoneBin _phoneBin;
  final PhoneVideos? _givenVideos;
  final sqflite.DatabaseFactory? _databases;
  final RealReminders _reminders;
  final Future<RuleBook> Function() _loadRules;
  late final Bin _bin = Bin(
    phone: _phoneBin,
    store: _store,
    seesEverything: _seesEverything,
  );

  final TextReader _text = TextReader();

  Future<ScanStore>? _opened;
  StagedScan? _scan;
  ScanTimes _times = ScanTimes();
  VideoScan? _videoScan;

  late final PhoneVideos _videos =
      _givenVideos ??
      (_hasVideos
          ? AndroidVideos()
          : throw UnimplementedError(
              'Videos on the iPhone are not built yet. They come with task A14.',
            ));

  bool get _hasVideos =>
      _givenVideos != null || defaultTargetPlatform == TargetPlatform.android;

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

  Future<ScanStore> _open() async => ScanStore.open(
    _factory,
    await _databasePath(),
    DecisionRules(await _loadRules()),
  );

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

  /// What the latest scan spent its time on, for the lab app and
  /// `docs/BENCH.md`. Not part of the contract.
  Map<String, ({int count, Duration time})> get scanTimes => _times.byLabel;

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
        if (_chats.contains(source)) ids.add(id);
        if (ids.length == limit) return ids;
      }
    }
    return ids;
  }

  static const Set<MediaSource> _chats = <MediaSource>{
    MediaSource.whatsapp,
    MediaSource.whatsappBusiness,
    MediaSource.telegram,
  };

  /// Brings back everything that we moved, for the lab app. Not part of the
  /// contract.
  Future<BinResult> restoreAll() async => _bin.bringBack(<String>[
    for (final note in await (await _store()).binNotes()) note.file.id,
  ]);

  @override
  Future<void> openSystemSettings() => _phone.openSystemSettings();

  @override
  Future<PhotoAccess> access() async =>
      photoAccessFrom(await _phone.permissionFacts());

  @override
  Future<PhotoAccess> requestAccess() async =>
      photoAccessFrom(await _phone.requestPermission());

  @override
  Stream<ScanProgress> scan({bool fresh = false}) async* {
    // Only one at a time. The earlier one says that it was cancelled.
    _scan?.stop();
    final scan = _scan = StagedScan(
      gallery: _gallery,
      images: _images,
      canRead: () async => _canRead(await access()),
      times: _times = ScanTimes(),
    );
    if (!_canRead(await access())) {
      yield const ScanProgress(
        stage: ScanStage.failed,
        done: 0,
        total: 0,
        foundCount: 0,
        foundBytes: 0,
      );
      return;
    }
    // Images may have come back from the bin in another app.
    await _bin.settle();
    yield* scan.run(await _store(), fresh: fresh);
  }

  static bool _canRead(PhotoAccess access) =>
      access == PhotoAccess.full || access == PhotoAccess.selectedOnly;

  @override
  Future<void> cancelScan() async {
    _scan?.stop();
    _videoScan?.stop();
  }

  // Videos. These become the contract's `VideoApi` when the owner has merged it
  // (see docs/CONTRACT_REQUESTS.md).

  Future<PhotoAccess> videoAccess() => _videos.access();

  /// Shows the system's question if it still can, then returns the answer.
  Future<PhotoAccess> requestVideoAccess() => _videos.requestAccess();

  /// Lists the videos, then finds the ones that are on the phone more than once.
  Stream<ScanProgress> scanVideos() async* {
    // Only one at a time. The earlier one says that it was cancelled.
    _videoScan?.stop();
    final scan = _videoScan = VideoScan(_videos);
    if (!_canRead(await videoAccess())) {
      yield const ScanProgress(
        stage: ScanStage.failed,
        done: 0,
        total: 0,
        foundCount: 0,
        foundBytes: 0,
      );
      return;
    }
    // Videos may have come back from the bin in another app.
    await _bin.settle();
    yield* scan.run(() async => (await _store()).videos);
  }

  Future<List<Finding>> _videoFindings() async =>
      videoFindings(await (await _store()).videos.all());

  Future<({int count, int bytes, int tickedCount, int tickedBytes})>
  videoSummary() async {
    final all = await _videoFindings();
    final ticked = all.where((f) => f.tickedInAdvance).toList();
    int sum(List<Finding> found) => found.fold(0, (n, f) => n + f.item.bytes);
    return (
      count: all.length,
      bytes: sum(all),
      tickedCount: ticked.length,
      tickedBytes: sum(ticked),
    );
  }

  /// The largest first.
  Future<List<Finding>> videos({int offset = 0, int limit = 120}) async =>
      (await _videoFindings()).skip(offset).take(limit).toList();

  @override
  Future<List<ShelfSummary>> shelves() async => (await _store()).shelves();

  @override
  Future<List<FestivalSummary>> festivals() async =>
      (await _store()).festivals();

  @override
  Future<List<Finding>> findings(
    Shelf shelf, {
    int offset = 0,
    int limit = 120,
    String? festivalKey,
  }) async => (await _store()).findings(
    shelf,
    offset: offset,
    limit: limit,
    festivalKey: festivalKey,
  );

  @override
  Future<Uint8List?> thumbnail(String id, {int size = 256}) async {
    final image = await _images.thumbnail(id, size);
    if (image != null || !_hasVideos) return image;
    return _videos.thumbnail(id, size);
  }

  @override
  Future<BinResult> moveToBin(List<String> ids) async {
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
    _scan?.stop();
    _videoScan?.stop();
    final before = _opened;
    // Whoever asks for the store meanwhile waits for the new, empty one.
    final after = _opened = () async {
      try {
        await (await before)?.close();
      } catch (_) {
        // It could not be opened, so there is nothing to close.
      }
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

/// Opens images on an Android phone.
final class _PhoneImages implements ImageSource {
  _PhoneImages(this._phone);

  final PhoneApi _phone;
  final SafetyReader _safety = SafetyReader();
  final TextReader _text = TextReader();

  static String _address(String id) =>
      'content://media/external/images/media/$id';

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
    final row = await _safety.read(_address(id));
    return row == null ? null : OpenedImage(row: row);
  }

  @override
  Future<String?> words(String id) async =>
      (await _text.read(_address(id)))?.text;
}
