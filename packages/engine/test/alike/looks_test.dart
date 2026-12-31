import 'dart:math';

import 'package:engine/src/alike/moment_print.dart';
import 'package:engine/src/alike/moment_taken.dart';
import 'package:engine/src/alike/own_photo_look.dart';
import 'package:engine/src/alike/own_photo_source.dart';
import 'package:engine/src/alike/photo_quality.dart';
import 'package:flutter_test/flutter_test.dart';

import 'pictures.dart';

/// Only pretend photos here. `tool/own_photos.py` does the same with real ones.
void main() {
  MomentPrint printOf(PhotoPixels pixels) {
    final (:rgba, :width, :height) = shrink(pixels, MomentPrint.previewSide);
    return MomentPrint.fromRgba(rgba, width: width, height: height)!;
  }

  bool alike(PhotoPixels a, PhotoPixels b) => printOf(a).looksLike(printOf(b));

  group('one moment', () {
    test('held a little differently', () {
      for (var seed = 1; seed <= 10; seed++) {
        final first = photo(seed);
        expect(alike(first, first), isTrue);
        expect(alike(first, photo(seed, moveX: 14, moveY: -9)), isTrue);
        expect(alike(first, photo(seed, turn: 0.02, light: 1.05)), isTrue);
        expect(
          alike(photo(seed, guest: 1), photo(seed, guest: 1, moveX: 10)),
          isTrue,
        );
      }
    });

    test('says what each of them shows', () {
      for (var seed = 1; seed <= 5; seed++) {
        final first = printOf(photo(seed));
        // The camera has moved by 40 of 512 pixels, the print has half as many.
        final right = first.frameOf(printOf(photo(seed, moveX: 40)))!;
        expect(right.left, closeTo(20, 1.5));
        expect(right.right, closeTo(276, 1.5));
        expect(right.top, closeTo(0, 1.5));
        expect(isWithin(right, first.frame), isFalse);
        expect(isWithin(first.frame, right), isFalse);
        final up = first.frameOf(printOf(photo(seed, moveY: -30)))!;
        expect(up.top, closeTo(-15, 1.5));
        expect(isWithin(up, first.frame), isFalse);
        final close = first.frameOf(printOf(photo(seed, moveX: 8, turn: 0.02)));
        expect(isWithin(close!, first.frame), isTrue);
      }
    });

    test('never another picture, or another shape', () {
      for (var seed = 1; seed <= 10; seed++) {
        expect(alike(photo(seed), photo(seed + 20)), isFalse);
        expect(
          alike(photo(seed), photo(seed, width: 384, height: 512)),
          isFalse,
        );
      }
    });

    test('never the same place with somebody else in it, or with nobody', () {
      for (var seed = 1; seed <= 10; seed++) {
        for (final size in const <double>[0.3, 0.15]) {
          final one = photo(seed, guest: 1, guestSize: size);
          final other = photo(seed, guest: 4, guestSize: size, moveX: 6);
          expect(alike(one, other), isFalse);
          expect(alike(one, photo(seed)), isFalse);
        }
      }
    });
  });

  group('quality', () {
    PhotoQuality of(PhotoPixels pixels) => PhotoQuality.fromRgba(
      pixels.rgba,
      width: pixels.width,
      height: pixels.height,
    )!;

    test('a sharp photo is not poor, and is sharper than a soft one', () {
      for (var seed = 1; seed <= 5; seed++) {
        final sharp = photo(seed);
        expect(of(sharp).isPoor, isFalse);
        final soft = blurred(sharp, 2, 2);
        expect(of(soft).sharpness, lessThan(of(sharp).sharpness));
        expect(of(blurred(sharp, 12, 12)).isBlurred, isTrue);
      }
    });

    test('one sharp thing before a soft wall is enough', () {
      final sharp = photo(3), soft = blurred(sharp, 12, 12);
      for (var y = 100; y < 300; y++) {
        final from = (y * 512 + 150) * 4;
        soft.rgba.setRange(from, from + 200 * 4, sharp.rgba, from);
      }
      expect(of(soft).isPoor, isFalse);
    });

    test('dark only when nothing can be made out', () {
      expect(of(photo(1, light: 0.08)).isDark, isTrue);
      expect(of(photo(1, light: 0.3)).isPoor, isFalse);
      // The moon.
      final night = photo(1, light: 0.05);
      for (var y = 0; y < 384; y++) {
        for (var x = 0; x < 512; x++) {
          if (pow(x - 200, 2) + pow(y - 90, 2) > 400) continue;
          final at = (y * 512 + x) * 4;
          night.rgba.fillRange(at, at + 3, 240);
        }
      }
      expect(of(night).isPoor, isFalse);
    });

    test('nothing to go by on a clear sky', () {
      final sky = photo(1);
      for (var i = 0; i < sky.rgba.length; i++) {
        if (i % 4 < 3) sky.rgba[i] = 150 + i ~/ 8192;
      }
      expect(of(sky).isPoor, isFalse);
    });
  });

  group('when it was taken', () {
    final added = DateTime(2026, 12, 23, 10, 15, 32);
    MomentTaken? taken(
      String name, {
      DateTime? addedAt,
      DateTime? changedAt,
      bool isCrowded = false,
    }) => momentTaken(
      name: name,
      addedAt: addedAt ?? added,
      changedAt: changedAt ?? addedAt ?? added,
      isCrowded: isCrowded,
    );

    test('the name says it, also after a move to another phone', () {
      final moved = DateTime(2026, 12, 28);
      for (final name in const <String>[
        'IMG_20261223_101530.jpg',
        '20261223_101530.jpg',
        'IMG20261223101530.jpg',
        'PXL_20261223_101530123.jpg',
        'IMG_20261223_101530_BURST001.jpg',
      ]) {
        final found = taken(name, addedAt: moved, isCrowded: true);
        expect(found!.at, DateTime.utc(2026, 12, 23, 10, 15, 30), reason: name);
      }
      expect(
        taken('PXL_20261223_101530123.jpg')!.clock,
        isNot(taken('IMG_20261223_101530.jpg')!.clock),
      );
    });

    test('else the list does, when that is sure', () {
      expect(taken('DSC_0042.jpg'), (at: added, clock: byThePhone));
      expect(taken('IMG_20269923_101530.jpg')!.clock, byThePhone);
      expect(taken('DSC_0042.jpg', isCrowded: true), isNull);
      expect(taken('DSC_0042.jpg', changedAt: DateTime(2025)), isNull);
    });

    test('an edited photo is known by its name or by its time', () {
      bool edited(String name, {Duration later = Duration.zero}) => isEdited(
        name: name,
        addedAt: added,
        changedAt: added.add(later),
        listKnowsEdits: false,
      );
      expect(edited('IMG_20261223_101530.jpg'), isFalse);
      expect(edited('PXL_20261223_101530123.MP.jpg'), isFalse);
      expect(edited('2026-12-23-10-15-30.jpg'), isFalse);
      expect(edited('IMG_1.jpg', later: const Duration(seconds: 20)), isFalse);
      // Turned black and white right after it was taken.
      expect(edited('IMG_1.jpg', later: const Duration(seconds: 50)), isTrue);
      expect(edited('IMG_1.jpg', later: const Duration(hours: 1)), isTrue);
      expect(edited('PXL_20261223_101530123-EDIT.jpg'), isTrue);
      expect(edited('PXL_20261223_101530123~2.jpg'), isTrue);
      expect(edited('20261223_101530(1).jpg'), isTrue);
    });
  });
}
