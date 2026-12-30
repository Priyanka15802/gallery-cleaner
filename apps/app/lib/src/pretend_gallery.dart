import 'dart:io';
import 'dart:typed_data';

import 'package:contracts/contracts.dart';
import 'package:flutter/foundation.dart';

/// The pretend engine with pictures that can be told apart, at a speed that
/// lets a person watch the shelves grow.
class PretendGallery extends FakeEngine {
  PretendGallery({
    super.count,
    super.startAccess,
    super.answer,
    super.tick = const Duration(milliseconds: 100),
  }) : super(behavesLikeIPhone: defaultTargetPlatform == TargetPlatform.iOS) {
    // As in the first version in the stores. A43 changes it in the real engine.
    behind = false;
  }

  @override
  Future<Uint8List?> thumbnail(String id, {int size = 256}) async {
    if (await super.thumbnail(id, size: size) == null) return null;
    return _picture(id);
  }

  /// Every third video that waits for the person looks like a greeting here.
  @override
  Future<List<Finding>> videos({int offset = 0, int limit = 120}) async =>
      <Finding>[
        for (final finding in await super.videos(offset: offset, limit: limit))
          _looksLikeGreeting(finding)
              ? Finding(
                  item: finding.item,
                  shelf: finding.shelf,
                  confidence: finding.confidence,
                  reasons: <Reason>[...finding.reasons, Reason.greetingText],
                )
              : finding,
      ];

  static bool _looksLikeGreeting(Finding finding) =>
      finding.shelf == Shelf.notSure &&
      finding.guards.isEmpty &&
      int.parse(finding.item.id.split('-').last) % 3 == 0;

  static const int _width = 48;
  static const int _height = 60;

  static const List<(int, int)> _skies = <(int, int)>[
    (0xF6C177, 0xE76F51),
    (0x8ECAE6, 0x219EBC),
    (0xCDE7B0, 0x5B8E5A),
    (0xF9D5E5, 0xC9577A),
    (0xFFE8A3, 0xD99A2B),
    (0xBFD7EA, 0x3E5C76),
    (0xE8D8C4, 0x9C6644),
  ];

  /// A small sky with a sun over a hill.
  static Uint8List _picture(String id) {
    final number = int.tryParse(id.split('-').last) ?? 0;
    final (top, bottom) = _skies[number % _skies.length];
    final sunX = 10 + (number * 7) % 28;
    final sunY = 12 + (number * 5) % 18;
    final sunSize = 5 + number % 5;
    final hill = 40 + number % 10;
    final rows = BytesBuilder();
    for (var y = 0; y < _height; y++) {
      rows.addByte(0);
      for (var x = 0; x < _width; x++) {
        final dx = x - sunX;
        final dy = y - sunY;
        final onSun = dx * dx + dy * dy < sunSize * sunSize;
        final onHill = y > hill + (x - 24) * (x - 24) ~/ 60;
        for (final shift in const <int>[16, 8, 0]) {
          final a = (top >> shift) & 0xFF;
          final b = (bottom >> shift) & 0xFF;
          final sky = a + (b - a) * y ~/ _height;
          rows.addByte(
            onSun
                ? 0xFB
                : onHill
                ? b * 2 ~/ 3
                : sky,
          );
        }
      }
    }
    final header = ByteData(13)
      ..setUint32(0, _width)
      ..setUint32(4, _height)
      ..setUint8(8, 8)
      ..setUint8(9, 2);
    return (BytesBuilder()
          ..add(const <int>[0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A])
          ..add(_chunk('IHDR', header.buffer.asUint8List()))
          ..add(_chunk('IDAT', zlib.encode(rows.takeBytes())))
          ..add(_chunk('IEND', const <int>[])))
        .takeBytes();
  }

  static Uint8List _chunk(String name, List<int> data) {
    final body = <int>[...name.codeUnits, ...data];
    final length = ByteData(4)..setUint32(0, data.length);
    final check = ByteData(4)..setUint32(0, _crc(body));
    return Uint8List.fromList(<int>[
      ...length.buffer.asUint8List(),
      ...body,
      ...check.buffer.asUint8List(),
    ]);
  }

  static int _crc(List<int> data) {
    var crc = 0xFFFFFFFF;
    for (final byte in data) {
      crc ^= byte;
      for (var i = 0; i < 8; i++) {
        crc = crc.isOdd ? (crc >> 1) ^ 0xEDB88320 : crc >> 1;
      }
    }
    return crc ^ 0xFFFFFFFF;
  }
}
