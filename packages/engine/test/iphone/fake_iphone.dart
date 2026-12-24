import 'dart:typed_data';

import 'package:engine/src/iphone/iphone_messages.g.dart';
import 'package:engine/src/messages.g.dart';

PhotoRow photo(
  String id, {
  String? name = 'IMG_0001.JPG',
  int? bytes = 1000,
  int taken = 100,
  int? changed,
  bool isScreenshot = false,
  bool hasCameraExtras = false,
}) => PhotoRow(
  id: id,
  name: name,
  bytes: bytes,
  width: 800,
  height: 600,
  takenAtSeconds: taken,
  changedAtSeconds: changed ?? taken,
  isFavourite: false,
  isScreenshot: isScreenshot,
  hasCameraExtras: hasCameraExtras,
);

/// An iPhone's photo library in memory, in the order it lists them.
class FakePhotos extends IphoneApi {
  FakePhotos(this.photos, {this.albumsByTitle = const {}});

  final List<PhotoRow> photos;

  /// The ids in each album.
  final Map<String, List<String>> albumsByTitle;

  /// Ids that disappear between being listed and being described.
  final Set<String> gone = <String>{};
  final Map<String, PhotoReading> readings = <String, PhotoReading>{};
  final List<String> opened = <String>[];

  @override
  Future<List<AlbumRow>> albums() async => <AlbumRow>[
    for (final title in albumsByTitle.keys)
      AlbumRow(id: 'album $title', title: title),
  ];

  @override
  Future<List<String>> imageIds(String? albumId) async => albumId == null
      ? <String>[for (final photo in photos) photo.id]
      : albumsByTitle[albumId.substring('album '.length)]!;

  @override
  Future<List<PhotoRow>> images(List<String> ids) async => <PhotoRow>[
    for (final photo in photos.reversed)
      if (ids.contains(photo.id) && !gone.contains(photo.id)) photo,
  ];

  @override
  Future<Uint8List?> contentKey(String id) async =>
      readings[id]?.file?.contentKey;

  @override
  Future<PhotoReading?> read(String id, int side, int previewSide) async {
    opened.add(id);
    return readings[id];
  }
}

class FakeIphone extends PhoneApi {
  FakeIphone({this.folder = '', this.allowed = true});

  final String folder;
  final bool allowed;

  @override
  Future<String> privateFolder() async => folder;

  @override
  Future<PermissionFacts> permissionFacts() async => PermissionFacts(
    all: allowed,
    selected: false,
    asked: true,
    refused: !allowed,
    wouldExplain: allowed ? null : false,
  );
}
