import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:engine/src/repeats/image_fingerprint.dart';
import 'package:flutter_test/flutter_test.dart';

/// Decodes a drawn test image into a small preview, as the phone does.
Future<ImageFingerprint> fingerprintOf(String name) async {
  final bytes = File('test/repeats/fixtures/$name').readAsBytesSync();
  final descriptor = await ui.ImageDescriptor.encoded(
    await ui.ImmutableBuffer.fromUint8List(bytes),
  );
  final scale = 256 / math.max(descriptor.width, descriptor.height);
  final codec = await descriptor.instantiateCodec(
    targetWidth: (descriptor.width * scale).round(),
    targetHeight: (descriptor.height * scale).round(),
  );
  final image = (await codec.getNextFrame()).image;
  final pixels = await image.toByteData();
  return ImageFingerprint.fromRgba(
    pixels!.buffer.asUint8List(),
    width: image.width,
    height: image.height,
  )!;
}

/// Opaque RGBA pixels, coloured by position.
Uint8List draw(int width, int height, int Function(int x, int y) grey) {
  final rgba = Uint8List(width * height * 4);
  for (var y = 0; y < height; y++) {
    for (var x = 0; x < width; x++) {
      final at = (y * width + x) * 4;
      rgba.fillRange(at, at + 3, grey(x, y));
      rgba[at + 3] = 255;
    }
  }
  return rgba;
}

void main() {
  group('a drawn card', () {
    late ImageFingerprint original;
    setUpAll(() async => original = await fingerprintOf('morning.jpg'));

    for (final copy in <String>[
      'morning_compressed.jpg',
      'morning_800.jpg',
      'morning_320.jpg',
      'morning_forwarded_twice.jpg',
    ]) {
      test('looks like $copy', () async {
        expect(original.looksLike(await fingerprintOf(copy)), isTrue);
      });
    }

    for (final other in <String>[
      'morning_other_words.jpg',
      'morning_cropped.jpg',
      'night.jpg',
    ]) {
      test('does not look like $other', () async {
        expect(original.looksLike(await fingerprintOf(other)), isFalse);
      });
    }

    test('has nearly the same hash with other words, so the hash alone is '
        'not enough', () async {
      final other = await fingerprintOf('morning_other_words.jpg');
      expect(
        ImageFingerprint.hashDistance(original.hash, other.hash),
        lessThanOrEqualTo(ImageFingerprint.maxHashDistance),
      );
    });
  });

  group('the hash', () {
    test('sets a bit where the left neighbour is brighter', () {
      final darkerToTheRight = ImageFingerprint.fromRgba(
        draw(90, 80, (x, y) => 255 - x * 2),
        width: 90,
        height: 80,
      )!;
      final brighterToTheRight = ImageFingerprint.fromRgba(
        draw(90, 80, (x, y) => x * 2),
        width: 90,
        height: 80,
      )!;
      expect(darkerToTheRight.hash, -1);
      expect(brighterToTheRight.hash, 0);
    });

    test('counts differing bits, the top one included', () {
      expect(ImageFingerprint.hashDistance(0, 0), 0);
      expect(ImageFingerprint.hashDistance(0, -1), 64);
      expect(ImageFingerprint.hashDistance(1, 0x4000000000000000), 2);
      expect(ImageFingerprint.hashDistance(-0x8000000000000000, 0), 1);
    });
  });

  test('a preview one pixel wider still looks the same', () {
    int stripes(double part) => 128 + (100 * math.sin(part * 12)).round();
    final a = ImageFingerprint.fromRgba(
      draw(200, 256, (x, y) => stripes((x + 0.5) / 200)),
      width: 200,
      height: 256,
    )!;
    final b = ImageFingerprint.fromRgba(
      draw(201, 256, (x, y) => stripes((x + 0.5) / 201)),
      width: 201,
      height: 256,
    )!;
    expect(a.looksLike(b), isTrue);
  });

  test('a plain or tiny preview has no fingerprint', () {
    expect(
      ImageFingerprint.fromRgba(
        draw(64, 64, (x, y) => 250 + (x + y) % 3),
        width: 64,
        height: 64,
      ),
      isNull,
    );
    expect(
      ImageFingerprint.fromRgba(
        draw(31, 64, (x, y) => x * 8),
        width: 31,
        height: 64,
      ),
      isNull,
    );
  });

  test('a page of paper has no fingerprint, however its lines differ', () {
    // Three dark lines of writing on white, as on a bill.
    int paper(int x, int y) => y % 60 < 8 && x > 20 && x < 150 ? 40 : 250;
    expect(
      ImageFingerprint.fromRgba(draw(180, 240, paper), width: 180, height: 240),
      isNull,
    );
  });

  test('pixels that do not fit the size are refused', () {
    expect(
      () => ImageFingerprint.fromRgba(Uint8List(12), width: 64, height: 64),
      throwsArgumentError,
    );
  });
}
