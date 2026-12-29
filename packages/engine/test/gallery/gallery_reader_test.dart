import 'package:contracts/contracts.dart';
import 'package:engine/src/gallery/gallery_reader.dart';
import 'package:engine/src/messages.g.dart';
import 'package:engine/src/real_engine.dart';
import 'package:flutter_test/flutter_test.dart';

class _Phone extends PhoneApi {
  _Phone(int count, {this.all = true, this.selected = false})
    : rows = <GalleryRow>[for (var id = count; id > 0; id--) _row(id)];

  final List<GalleryRow> rows;
  final bool all;
  final bool selected;
  final List<int?> asked = <int?>[];

  /// Runs before each page is read, to change the gallery meanwhile.
  void Function()? beforePage;

  @override
  Future<PermissionFacts> permissionFacts() async => PermissionFacts(
    all: all,
    selected: selected,
    asked: true,
    refused: false,
    wouldExplain: false,
  );

  @override
  Future<List<GalleryRow>> listImages(int? beforeId, int limit) async {
    beforePage?.call();
    asked.add(beforeId);
    return rows
        .where((row) => beforeId == null || row.id < beforeId)
        .take(limit)
        .toList();
  }
}

GalleryRow _row(int id) => GalleryRow(
  id: id,
  folder: id.isEven ? 'DCIM/Camera/' : 'WhatsApp/Media/WhatsApp Images/',
  name: '$id.jpg',
  bytes: id * 1000,
  width: 720,
  height: 1280,
  addedAtSeconds: 1766463330,
  changedAtSeconds: 1766463300,
  isFavourite: false,
);

void main() {
  Future<List<int>> ids(_Phone phone, {int pageSize = 10}) async => [
    await for (final page in GalleryReader(
      phone,
      pageSize: pageSize,
      emptyWaits: const [Duration.zero, Duration.zero],
    ).pages())
      for (final image in page) int.parse(image.item.id),
  ];

  test('reads every image once, across pages', () async {
    final phone = _Phone(25);
    expect(await ids(phone), [for (var id = 25; id > 0; id--) id]);
    expect(phone.asked, [null, 16, 6]);
  });

  test('a last page that is exactly full, and an empty gallery', () async {
    expect(await ids(_Phone(20)), hasLength(20));
    expect(await ids(_Phone(0)), isEmpty);
  });

  test('an empty list is believed only when it stays empty', () async {
    final late = _Phone(0);
    late.beforePage = () {
      if (late.asked.length == 2) late.rows.add(_row(1));
    };
    expect(await ids(late), [1]);
    final empty = _Phone(0);
    expect(await ids(empty), isEmpty);
    expect(empty.asked, [null, null, null]);
    // The end of a gallery is no doubt.
    final full = _Phone(10);
    expect(await ids(full), hasLength(10));
    expect(full.asked, [null, 1]);
  });

  test('images that arrive or leave meanwhile hide no other image', () async {
    final phone = _Phone(25);
    var next = 100;
    phone.beforePage = () {
      if (phone.asked.isEmpty) return;
      phone.rows.insert(0, _row(next++));
      phone.rows.removeWhere((row) => row.id == 25 || row.id == 24);
    };
    expect(await ids(phone), [for (var id = 25; id > 0; id--) id]);
  });

  test('fills in the contract\'s item', () async {
    final page = await GalleryReader(_Phone(1)).pages().first;
    final image = page.single;
    expect(image.name, '1.jpg');
    expect(image.item.id, '1');
    expect(image.item.source, MediaSource.whatsapp);
    expect(image.item.bytes, 1000);
    expect((image.item.width, image.item.height), (720, 1280));
    expect(image.item.addedAt.toUtc(), DateTime.utc(2025, 12, 23, 4, 15, 30));
    expect(image.item.isVideo, isFalse);
  });

  test('without permission it fails instead of looking empty', () async {
    await expectLater(ids(_Phone(5, all: false)), throwsStateError);
  });

  test('counts by source, also with selected photos only', () async {
    final engine = RealEngine(phone: _Phone(1201, all: false, selected: true));
    final counts = await engine.countBySource().toList();
    // Small pages first: 50, 50, 100, 200, 400 and the rest.
    expect(counts, hasLength(6));
    expect(counts.last, {MediaSource.whatsapp: 601, MediaSource.camera: 600});
  });
}
