import 'package:contracts/contracts.dart';
import 'package:engine/src/gallery/gallery_reader.dart';
import 'package:engine/src/iphone/iphone_gallery.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_iphone.dart';

void main() {
  Future<List<GalleryImage>> list(FakePhotos photos, {int pageSize = 500}) =>
      IphoneGallery(
        FakeIphone(),
        photos,
        pageSize: pageSize,
      ).pages().expand((page) => page).toList();

  test('names the source from albums and what the phone knows', () async {
    final photos = FakePhotos(
      [
        photo('chat'),
        photo('business'),
        photo('telegram'),
        photo('own album'),
        photo('slash'),
        photo('screen', isScreenshot: true, hasCameraExtras: true),
        photo('live', hasCameraExtras: true),
        photo('sent as a file', name: 'IMG-20261223-WA0001.jpg'),
        photo('plain'),
        photo('nameless', name: null),
      ],
      albumsByTitle: {
        'WhatsApp': ['chat'],
        'WhatsApp Business': ['business'],
        'Telegram': ['telegram'],
        'Goa trip': ['own album'],
        // The person's own album, not a folder called Screenshots.
        'Work/Screenshots': ['slash'],
      },
    );
    final sources = {
      for (final image in await list(photos)) image.item.id: image.item.source,
    };
    expect(sources, {
      'chat': MediaSource.whatsapp,
      'business': MediaSource.whatsappBusiness,
      'telegram': MediaSource.telegram,
      'own album': MediaSource.other,
      'slash': MediaSource.other,
      'screen': MediaSource.screenshot,
      'live': MediaSource.camera,
      'sent as a file': MediaSource.whatsapp,
      'plain': MediaSource.other,
      'nameless': MediaSource.other,
    });
  });

  test('keeps the order over pages and skips what is gone', () async {
    final photos = FakePhotos([for (var i = 0; i < 7; i++) photo('$i')])
      ..gone.add('3');
    final images = await list(photos, pageSize: 3);
    expect(images.map((i) => i.item.id), ['0', '1', '2', '4', '5', '6']);
  });

  test('a size the phone does not know is zero', () async {
    final images = await list(FakePhotos([photo('a', bytes: null)]));
    expect(images.single.item.bytes, 0);
  });

  test('fails without permission', () {
    final gallery = IphoneGallery(
      FakeIphone(allowed: false),
      FakePhotos([photo('a')]),
    );
    expect(gallery.pages().toList(), throwsStateError);
  });
}
