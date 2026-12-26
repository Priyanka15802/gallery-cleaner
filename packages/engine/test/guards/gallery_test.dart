import 'dart:io';
import 'dart:ui';

import 'package:contracts/contracts.dart';
import 'package:engine/src/guards/image_look.dart';
import 'package:engine/src/guards/safety_facts.dart';
import 'package:engine/src/guards/safety_messages.g.dart';
import 'package:engine/src/rules/decision_rules.dart';
import 'package:flutter_test/flutter_test.dart';

import '../gallery.dart';
import '../rules/read_rule_book.dart';

/// The guards on the drawn images themselves. Draw them first with
/// `python3 testdata/make_gallery.py`. Without them this is skipped, except on
/// GitHub, where they are always drawn.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final skip = !TestGallery.isDrawn && Platform.environment['CI'] != 'true'
      ? 'The test gallery has not been drawn'
      : null;
  final rules = DecisionRules(readRuleBook());
  final gallery = TestGallery();
  final looks = <GalleryImage, ImageLook>{};

  setUpAll(() async {
    if (skip != null) return;
    for (final image in gallery.images) {
      looks[image] = await _look(TestGallery.file(image));
    }
  });

  Finding? decide(
    GalleryImage image, {
    String? text,
    List<FaceBox> faces = const <FaceBox>[],
  }) => rules.decide(
    gallery.facts(
      image,
      SafetyFacts(look: looks[image]!, faces: faces, lookedTwice: true),
      text: text,
    ),
  );
  bool ticks(Finding? finding) => finding?.tickedInAdvance ?? false;
  String describe(GalleryImage i) =>
      '${i['kind']} ${i['trap']} "${i['text']}" ${looks[i]!.flatShare}';

  bool isPaper(GalleryImage i) =>
      i['guards']!.isNotEmpty && i['guards'] != 'takenWithCamera';

  test('no guarded item is ticked, with its words or without', () {
    final guarded = gallery.images.where((i) => i['guards']!.isNotEmpty);
    expect(guarded.length, greaterThan(150));
    for (final text in <String?>[null, '']) {
      final wrong = guarded.where((i) => ticks(decide(i, text: text)));
      expect(wrong.map(describe), isEmpty);
    }
  }, skip: skip);

  test('nothing is ticked that must not be', () {
    final wrong = gallery.images.where(
      (i) => i['may_tick'] != 'yes' && ticks(decide(i)),
    );
    expect(wrong.map(describe), isEmpty);
  }, skip: skip);

  test('received papers are known by their layout alone', () {
    // An ID card has few lines, and a screenshot looks like a page anyway.
    final papers = gallery.images.where(
      (i) =>
          isPaper(i) &&
          i['kind'] != 'id_card' &&
          !<String>['camera', 'screenshot'].contains(i['source']),
    );
    expect(papers.length, greaterThan(75));
    final lost = papers.where((i) => !looks[i]!.isPage);
    expect(lost.map(describe), isEmpty);
  }, skip: skip);

  test('few cards are taken for a page', () {
    final may = gallery.images.where((i) => i['may_tick'] == 'yes').toList();
    final asPage = may.where((i) => looks[i]!.isPage);
    expect(asPage.length, lessThanOrEqualTo(may.length ~/ 50));
    expect(
      may.where((i) => ticks(decide(i))).length / may.length,
      greaterThan(0.78),
    );
  }, skip: skip);

  test('a face protects every image without a greeting', () {
    final face = <FaceBox>[
      FaceBox(left: 0.4, top: 0.4, right: 0.6, bottom: 0.6),
    ];
    final wordless = gallery.images.where((i) => i['text']!.isEmpty);
    expect(wordless.length, greaterThan(50));
    for (final image in wordless) {
      expect(decide(image, faces: face)!.guards, contains(Guard.faceInPhoto));
    }
  }, skip: skip);
}

Future<ImageLook> _look(File file) async {
  final buffer = await ImmutableBuffer.fromUint8List(file.readAsBytesSync());
  final codec = await instantiateImageCodecWithSize(
    buffer,
    getTargetSize: (width, height) => width >= height
        ? const TargetImageSize(width: ImageLook.previewSide)
        : const TargetImageSize(height: ImageLook.previewSide),
  );
  final image = (await codec.getNextFrame()).image;
  final rgba = (await image.toByteData())!.buffer.asUint8List();
  final look = ImageLook.fromRgba(
    rgba,
    width: image.width,
    height: image.height,
  );
  image.dispose();
  codec.dispose();
  return look;
}
