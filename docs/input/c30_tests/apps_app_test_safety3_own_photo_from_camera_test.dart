// Track C, task C30, finding 2 in docs/input/safety3.md. Fails on main of
// 27 December 2026 (638f528). Copy it to
// apps/app/test/safety3_own_photo_from_camera_test.dart.
//
// `MemoryApi.ownPhoto` promises a photo that the phone's camera took, "never a
// picture from a chat, a screenshot, a paper or anything in the bin", and the
// policy in the app says "one photo that your phone's camera took". The app
// checks the year and the ids that the person did not want
// (lib/src/state/kept_photo.dart:147-149), but not where the item came from,
// nor that it is a photo, so a screenshot, an image from a chat or a video
// frame that the engine hands over by mistake stands full size on Done, where
// others may be looking. One line in `_find` (`item.source !=
// MediaSource.camera || item.isVideo`) holds the promise whatever the engine
// does. Until A34 to A38, only the pretend engine answers this.

import 'package:app/l10n/app_text.dart';
import 'package:app/src/app.dart';
import 'package:app/src/pretend_gallery.dart';
import 'package:app/src/state/phone_notes.dart';
import 'package:app/src/widgets/kept_photo_card.dart';
import 'package:contracts/contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

/// An engine that hands over the wrong kind of item as an own photo.
class _Wrong extends PretendGallery {
  _Wrong(this.source, {this.video = false})
    : super(count: 300, startAccess: PhotoAccess.full, tick: Duration.zero);

  final MediaSource source;
  final bool video;

  @override
  Future<MediaItem?> ownPhoto(
    DateTime day, {
    Set<String> without = const <String>{},
  }) async {
    final photo = await super.ownPhoto(day, without: without);
    if (photo == null) return null;
    return MediaItem(
      id: photo.id,
      source: source,
      bytes: photo.bytes,
      width: photo.width,
      height: photo.height,
      addedAt: photo.addedAt,
      isVideo: video,
    );
  }
}

void main() {
  for (final (source, video) in <(MediaSource, bool)>[
    (MediaSource.screenshot, false),
    (MediaSource.whatsapp, false),
    (MediaSource.download, false),
    (MediaSource.camera, true),
  ]) {
    testWidgets('Done shows no own photo that is not a camera photo: '
        '${source.name}${video ? ', a video' : ''}', (tester) async {
      tester.view
        ..physicalSize = const Size(360, 740)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final text = await AppText.delegate.load(const Locale('en'));
      // Past the card about Pro and the question for a rating.
      final notes = MemoryNotes()
        ..write('pro_card_shown', 'yes').ignore()
        ..write('rating_asked_times', '2').ignore();
      await tester.pumpWidget(
        GalleryApp(
          engine: _Wrong(source, video: video),
          store: FakeStore(),
          notes: notes,
          locale: const Locale('en'),
          now: () => DateTime(2026, 12, 28, 21),
        ),
      );
      await tester.pumpAndSettle();
      Finder button(String label) => find.widgetWithText(KitButton, label);
      Future<void> tap(Finder target) async {
        await tester.ensureVisible(target);
        await tester.pumpAndSettle();
        await tester.tap(target);
        await tester.pumpAndSettle();
      }

      await tap(button(text.welcomeButton));
      tester
          .state<NavigatorState>(find.byType(Navigator))
          .pushNamed('/review', arguments: Shelf.goodMorning)
          .ignore();
      await tester.pumpAndSettle();
      await tap(button(text.reviewMove));
      await tap(button(text.reviewMove).last);
      expect(find.text(text.doneTitle), findsOneWidget);

      expect(find.byType(KeptPhotoCard), findsNothing);
      expect(find.text(text.keptTitle), findsNothing);
    });
  }
}
