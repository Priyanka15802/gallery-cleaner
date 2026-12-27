import 'dart:io';
import 'dart:typed_data';
import 'dart:ui';

import 'package:contracts/contracts.dart';
import 'package:engine/src/guards/image_look.dart';
import 'package:engine/src/guards/safety_facts.dart';
import 'package:engine/src/guards/safety_messages.g.dart';
import 'package:engine/src/messages.g.dart';
import 'package:engine/src/real_engine.dart';
import 'package:engine/src/scan/staged_scan.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../gallery.dart';
import '../rules/read_rule_book.dart';
import 'fake_phone.dart';

/// The whole scan on the drawn images themselves, with their real bytes and
/// real pixels. Only the words come from the labels, because reading them
/// needs a phone. Skipped without the drawn gallery, except on GitHub.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final skip = !TestGallery.isDrawn && Platform.environment['CI'] != 'true'
      ? 'The test gallery has not been drawn'
      : null;

  test(
    'scans the test gallery',
    () async {
      sqfliteFfiInit();
      final images = TestGallery().images;
      final phone = _Phone(images);
      addTearDown(() => phone.folder.deleteSync(recursive: true));
      final engine = RealEngine(
        later: FakeLater(),
        condition: FakeCondition(),
        phone: phone,
        images: _Files(images),
        databases: databaseFactoryFfiNoIsolate,
        loadRules: () async => readRuleBook(),
      );
      final last = await engine.scan().last;
      expect(last.stage, ScanStage.done);
      expect(last.total, images.length);
      // ignore: avoid_print
      print(await engine.explainTicks());

      final findings = <int, Finding>{
        for (final shelf in Shelf.values)
          for (final finding in await engine.findings(shelf, limit: 10000))
            int.parse(finding.item.id): finding,
      };
      String describe(int i) =>
          '${images[i]['path']} ${images[i]['kind']} ${findings[i]?.shelf.name}';

      final ticked = <int>[
        for (final MapEntry(key: i, value: f) in findings.entries)
          if (f.tickedInAdvance) i,
      ];
      final wrong = ticked.where((i) {
        if (images[i]['may_tick'] == 'yes') return false;
        // The best copy of a greeting whose other copy was not recognised is a
        // greeting like any other.
        final isLoneGreeting =
            images[i]['copy_kind'] == 'original' &&
            findings[i]!.copyGroup == null &&
            findings[i]!.shelf.name == images[i]['shelf'];
        return !isLoneGreeting;
      });
      expect(wrong.map(describe), isEmpty);
      expect(last.foundCount, ticked.length);

      final byGroup = <String, List<int>>{};
      var exact = 0, exactFound = 0, near = 0, nearFound = 0;
      for (final (i, image) in images.indexed) {
        final group = findings[i]?.copyGroup;
        if (group != null) byGroup.putIfAbsent(group, () => []).add(i);
        switch (image['copy_kind']) {
          case 'exact':
            exact++;
            exactFound += group == null ? 0 : 1;
          case 'resized' || 'recompressed':
            near++;
            nearFound += group == null ? 0 : 1;
        }
      }
      final mixed = byGroup.values.where(
        (group) => group.map((i) => images[i]['copy_group']).toSet().length > 1,
      );
      expect(mixed.map((g) => g.map(describe).toList()), isEmpty);
      expect(exactFound, exact);
      expect(nearFound / near, greaterThan(0.7));
      final size = File('${phone.folder.path}/scan.db').lengthSync();

      // Keep the original of every copy. It is then safe, the best copy
      // stays unticked, and the other copies can still go. No other picture is touched.
      final originals = <int>[
        for (final (i, image) in images.indexed)
          if (image['copy_kind'] == 'original') i,
      ];
      final keeping = Stopwatch()..start();
      await engine.keep([for (final i in originals) '$i']);
      keeping.stop();
      final after = <int, Finding>{
        for (final shelf in Shelf.values)
          for (final finding in await engine.findings(shelf, limit: 10000))
            int.parse(finding.item.id): finding,
      };
      final keptGroups = {for (final i in originals) images[i]['copy_group']};
      var nearSafe = 0, nearCopies = 0;
      final others = <int>[];
      for (final MapEntry(key: i, value: f) in after.entries) {
        final kind = images[i]['copy_kind'];
        final isNear = kind == 'resized' || kind == 'recompressed';
        if (originals.contains(i) || !f.guards.contains(Guard.keptByUser)) {
          if (isNear && f.shelf == Shelf.copies) nearCopies++;
          continue;
        }
        if (isNear) nearSafe++;
        if (!keptGroups.contains(images[i]['copy_group'])) others.add(i);
      }
      expect(others.map(describe), isEmpty);
      expect(
        originals.map((i) => after[i]?.tickedInAdvance ?? false),
        everyElement(isFalse),
      );
      expect(nearSafe + nearCopies, greaterThanOrEqualTo(nearFound));
      // ignore: avoid_print
      print(
        'after Keep: $nearSafe of $near near copies are safe and $nearCopies '
        'can go as copies, in '
        '${keeping.elapsedMilliseconds} ms',
      );
      // ignore: avoid_print
      print({
        for (final MapEntry(:key, :value) in engine.scanTimes.entries)
          key: value.count,
      });
      // ignore: avoid_print
      print(
        '${ticked.length} ticked, exact copies $exactFound of $exact, '
        'near copies $nearFound of $near, database ${size ~/ 1024} KB',
      );
    },
    skip: skip,
    timeout: const Timeout(Duration(minutes: 3)),
  );
}

class _Phone extends PhoneApi {
  _Phone(this.images) : folder = Directory.systemTemp.createTempSync('scan');

  final List<GalleryImage> images;
  final Directory folder;

  @override
  Future<String> privateFolder() async => folder.path;

  @override
  Future<PermissionFacts> permissionFacts() async => PermissionFacts(
    all: true,
    selected: false,
    asked: true,
    refused: false,
    wouldExplain: false,
  );

  @override
  Future<List<GalleryRow>> listImages(int? beforeId, int limit) async => [
    for (
      var id = (beforeId ?? images.length) - 1, n = 0;
      id >= 0 && n < limit;
      id--, n++
    )
      GalleryRow(
        id: id,
        folder: File(images[id]['path']!).parent.path,
        name: images[id]['path']!.split('/').last,
        bytes: int.parse(images[id]['bytes']!),
        width: int.parse(images[id]['width']!),
        height: int.parse(images[id]['height']!),
        addedAtSeconds:
            DateTime.parse(images[id]['date']!.substring(0, 19))
                .millisecondsSinceEpoch ~/
            1000,
        changedAtSeconds: 1,
        isFavourite: false,
      ),
  ];
}

class _Files implements ImageSource {
  _Files(this.images);

  final List<GalleryImage> images;

  File _file(String id) => TestGallery.file(images[int.parse(id)]);

  /// `make_gallery.py` wrote it down from the finished file.
  @override
  Future<String?> contentKey(String id) async =>
      images[int.parse(id)]['sha256'];

  @override
  Future<OpenedImage?> open(String id) async {
    final buffer = await ImmutableBuffer.fromUint8List(
      _file(id).readAsBytesSync(),
    );
    final codec = await instantiateImageCodecWithSize(
      buffer,
      getTargetSize: (width, height) => width >= height
          ? const TargetImageSize(width: ImageLook.previewSide)
          : const TargetImageSize(height: ImageLook.previewSide),
    );
    final image = (await codec.getNextFrame()).image;
    final pixels = (await image.toByteData())!;
    final row = SafetyRow(
      isFavourite: false,
      cameraMake: null,
      cameraModel: null,
      hasExposure: false,
      faces: <FaceBox>[],
      previewWidth: image.width,
      previewHeight: image.height,
      previewRgba: Uint8List.fromList(pixels.buffer.asUint8List()),
    );
    image.dispose();
    codec.dispose();
    return OpenedImage(row: row);
  }

  @override
  Future<CloserLook?> lookCloser(String id) async => const CloserLook();

  @override
  Future<ReadWords?> words(
    String id, {
    double top = 0,
    double bottom = 1,
  }) async => (
    text: part(images[int.parse(id)]['text']!, ' | ', top, bottom),
    seesUnread: false,
  );

  @override
  Future<Uint8List?> thumbnail(String id, int size) async => null;
}
