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

final FoundBox _middle = FoundBox(left: 0.1, top: 0.4, right: 0.9, bottom: 0.6);

/// A smooth card in two colours with these words on it. Cards with the same
/// number of [stripes] are the same picture.
PhotoReading reading(
  String words, {
  int stripes = 1,
  PhotoFile? file,
  List<ReadLine>? lines,
  List<ReadLine>? hindiLines = const <ReadLine>[],
  List<FoundBox>? textAreas,
  List<ImageLabel> labels = const <ImageLabel>[],
}) => PhotoReading(
  isFavourite: false,
  file: file,
  faces: <FoundBox>[],
  lines:
      lines ?? <ReadLine>[ReadLine(text: words, confidence: 1, box: _middle)],
  textAreas: textAreas ?? <FoundBox>[_middle],
  hindiLines: hindiLines,
  labels: labels,
  previewWidth: 64,
  previewHeight: 64,
  previewRgba: Uint8List.fromList(<int>[
    for (var i = 0; i < 64 * 64; i++) ...<int>[
      i % 64 * stripes ~/ 32 % 2 == 0 ? 200 : 40,
      90,
      60,
      255,
    ],
  ]),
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

  /// What the person answers, and how often they were asked.
  bool saysYes = true;
  int questions = 0;

  /// The phone does not let an app delete these.
  final Set<String> locked = <String>{};

  /// Runs before a list of ids is given.
  void Function()? beforeListing;

  @override
  Future<List<AlbumRow>> albums() async => <AlbumRow>[
    for (final title in albumsByTitle.keys)
      AlbumRow(id: 'album $title', title: title),
  ];

  @override
  Future<List<String>> imageIds(String? albumId) async {
    beforeListing?.call();
    return albumId == null
        ? <String>[for (final photo in photos) photo.id]
        : albumsByTitle[albumId.substring('album '.length)]!;
  }

  /// Whose name was asked for.
  final List<String> named = <String>[];

  @override
  Future<List<PhotoRow>> images(
    List<String> ids,
    Map<String, int> known,
  ) async {
    final rows = <PhotoRow>[];
    for (final photo in photos.reversed) {
      if (!ids.contains(photo.id) || gone.contains(photo.id)) continue;
      if (known[photo.id] != photo.changedAtSeconds) {
        named.add(photo.id);
        rows.add(photo);
        continue;
      }
      rows.add(
        PhotoRow.decode(photo.encode())
          ..name = null
          ..bytes = null
          ..isUnchanged = true,
      );
    }
    return rows;
  }

  @override
  Future<Uint8List?> contentKey(String id) async =>
      readings[id]?.file?.contentKey;

  @override
  Future<PhotoReading?> read(String id, int side, int previewSide) async {
    opened.add(id);
    return readings[id];
  }

  /// Whoever the second look finds. Nobody when it is not here.
  final Map<String, FoundPeople> people = <String, FoundPeople>{};

  @override
  Future<FoundPeople?> findPeople(String id, int side, double part) async =>
      people[id] ?? FoundPeople(faces: <FoundBox>[], bodies: <FoundBox>[]);

  @override
  Future<List<String>?> moveToRecentlyDeleted(List<String> ids) async {
    questions++;
    if (!saysYes) return null;
    final moved = <String>[
      for (final id in ids)
        if (!locked.contains(id)) id,
    ];
    photos.removeWhere((photo) => moved.contains(photo.id));
    return moved;
  }
}

class FakeIphone extends PhoneApi {
  FakeIphone({this.folder = '', this.allowed = true});

  final String folder;
  bool allowed;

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
