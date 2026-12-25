import 'dart:convert';
import 'dart:typed_data';

import 'package:engine/src/videos/video_messages.g.dart';

import '../scan/fake_phone.dart';

/// The videos in the gallery of a [FakePhone].
class FakeVideos extends VideoPhoneApi {
  FakeVideos(this.phone);

  final FakePhone phone;
  bool granted = true;

  /// Runs before a file is compared.
  Future<void> Function(int id)? beforeComparing;

  /// Runs after a page of the list was read.
  void Function()? afterPage;

  @override
  Future<VideoPermissionFacts> permissionFacts() async => VideoPermissionFacts(
    all: granted,
    selected: false,
    asked: granted,
    refused: false,
    wouldExplain: false,
  );

  @override
  Future<VideoPermissionFacts> requestPermission() {
    granted = true;
    return permissionFacts();
  }

  @override
  Future<List<VideoRow>> list(int? beforeId, int limit) async {
    final ids =
        phone.images.keys
            .where((id) => phone.images[id]!.isVideo)
            .where((id) => beforeId == null || id < beforeId)
            .where((id) => !phone.bin.inside.contains(id))
            .toList()
          ..sort((a, b) => b.compareTo(a));
    afterPage?.call();
    return <VideoRow>[
      for (final id in ids.take(limit))
        if (phone.images[id] case final video?)
          VideoRow(
            id: id,
            folder: video.folder,
            name: 'image-$id.jpg',
            bytes: video.bytes,
            width: video.width,
            height: video.width,
            addedAtSeconds: video.addedAt.millisecondsSinceEpoch ~/ 1000,
            changedAtSeconds: video.changedAt,
            isFavourite: video.isFavourite,
          ),
    ];
  }

  @override
  Future<Uint8List?> contentKey(int id) async {
    phone.hashed.add(id);
    await beforeComparing?.call(id);
    return utf8.encode(phone.images[id]?.content ?? 'only $id');
  }
}
