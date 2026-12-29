import 'dart:async';

import 'package:app/l10n/app_text.dart';
import 'package:app/src/app.dart';
import 'package:app/src/screens/review_screen.dart';
import 'package:app/src/screens/videos_screen.dart';
import 'package:app/src/state/review_controller.dart';
import 'package:app/src/widgets/more_list.dart';
import 'package:app/src/words.dart';
import 'package:contracts/contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

import 'support/video_phone.dart';

/// A phone that goes on looking for greetings after the list is complete.
class _Slow extends VideoPhone {
  _Slow() : super(videoState: PhotoAccess.full);

  final StreamController<void> _more = StreamController<void>.broadcast();
  bool _over = false;
  final Set<String> known = <String>{};

  void looksLikeGreeting(Iterable<String> ids) {
    known.addAll(ids);
    _more.add(null);
  }

  void finish() {
    _over = true;
    _more.add(null);
  }

  @override
  Stream<ScanProgress> scanVideos() async* {
    ScanProgress? last;
    await for (final now in super.scanVideos()) {
      if (now.isFinished) {
        last = now;
        break;
      }
      yield now;
    }
    ScanProgress at(ScanStage stage) => ScanProgress(
      stage: stage,
      done: known.length,
      total: last!.total,
      foundCount: last.foundCount,
      foundBytes: last.foundBytes,
    );
    yield at(ScanStage.reading);
    while (!_over) {
      await _more.stream.first;
      if (!_over) yield at(ScanStage.reading);
    }
    yield at(ScanStage.done);
  }

  /// Copies among the greetings too, as the engine can say.
  @override
  Future<List<Finding>> videos({int offset = 0, int limit = 120}) async =>
      <Finding>[
        for (final f in await super.videos(offset: offset, limit: limit))
          Finding(
            item: f.item,
            shelf: f.shelf,
            confidence: f.confidence,
            guards: f.guards,
            copyGroup: f.copyGroup,
            isBestCopy: f.isBestCopy,
            reasons: <Reason>[
              Reason.receivedOnChat,
              if (known.contains(f.item.id)) Reason.greetingText,
            ],
          ),
      ];
}

late AppText text;

Finder get card => find.widgetWithText(MoreRow, text.videosGreetings);

Future<void> openVideos(
  WidgetTester tester,
  EngineApi phone, {
  StoreApi? store,
}) async {
  tester.view
    ..physicalSize = const Size(360, 740)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  text = await AppText.delegate.load(const Locale('en'));
  await tester.pumpWidget(
    GalleryApp(
      key: UniqueKey(),
      engine: phone,
      store: store ?? FakeStore(start: ProStatus.pro),
      locale: const Locale('en'),
    ),
  );
  await tester.pumpAndSettle();
  await tap(tester, find.widgetWithText(KitButton, text.welcomeButton));
  await tap(tester, find.widgetWithText(MoreRow, text.videosTitle));
}

Future<void> tap(WidgetTester tester, Finder what) async {
  await tester.ensureVisible(what.last);
  await tester.pumpAndSettle();
  await tester.tap(what.last);
  await tester.pumpAndSettle();
}

String picked(int count) => text.videosPicked(count, text.number(count));

void main() {
  testWidgets('the card shows number and size, and only greetings inside', (
    tester,
  ) async {
    final phone = VideoPhone(videoState: PhotoAccess.full);
    await openVideos(tester, phone);
    final all = await ReviewController.greetingVideos(phone);
    final bytes = all.fold(0, (sum, f) => sum + f.item.bytes);
    expect(all, isNotEmpty);
    expect(
      find.text(
        text.videosGreetingsFound(
          all.length,
          text.number(all.length),
          text.size(bytes),
        ),
      ),
      findsOneWidget,
    );

    await tap(tester, card);
    expect(find.text(text.videosGreetingsNote), findsOneWidget);
    expect(find.text(picked(0)), findsOneWidget);
    await tap(tester, find.widgetWithText(KitButton, text.screenshotsTickYear));
    expect(find.text(picked(all.length)), findsOneWidget);
    await tap(tester, find.widgetWithText(KitButton, text.reviewMove));
    // The same question as on every shelf. Nothing has moved yet.
    expect(
      find.text(text.videosConfirmTitle(all.length, text.number(all.length))),
      findsOneWidget,
    );
    expect((await phone.binState()).count, 0);
    await tap(tester, find.widgetWithText(KitButton, text.reviewMove));
    expect((await phone.binState()).count, all.length);

    // The list behind no longer shows them, and the card is gone.
    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await tester.pumpAndSettle();
    expect(find.byType(VideosScreen), findsOneWidget);
    expect(card, findsNothing);
    for (final finding in all) {
      expect(find.byKey(ValueKey<String>(finding.item.id)), findsNothing);
    }
  });

  testWidgets('the list is there at once, and the card comes later', (
    tester,
  ) async {
    final phone = _Slow();
    await openVideos(tester, phone);
    expect(find.text(text.videosHint), findsOneWidget);
    expect(card, findsNothing);

    // A tick of the person's stays while the engine goes on.
    final free = (await phone.videos(limit: 1000))
        .firstWhere((f) => f.shelf == Shelf.notSure);
    await tap(tester, find.byKey(ValueKey<String>(free.item.id)));
    final ticked = tester
        .widgetList<ImageTile>(find.byType(ImageTile))
        .where((tile) => tile.ticked)
        .length;

    phone
      ..looksLikeGreeting(<String>[free.item.id])
      ..finish();
    await tester.pumpAndSettle();
    final left = tester
        .widgetList<ImageTile>(find.byType(ImageTile))
        .where((tile) => tile.ticked)
        .length;
    expect(left, ticked);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, 5000));
    await tester.pumpAndSettle();
    expect(card, findsOneWidget);
  });

  test('nothing is ticked in advance, not even an extra copy', () async {
    final phone = _Slow();
    phone.finish();
    await phone.scanVideos().drain<void>();
    final all = await phone.videos(limit: 1000);
    phone.known.addAll(all.map((f) => f.item.id));
    // Otherwise this would prove nothing.
    expect(all.where((f) => f.tickedInAdvance), isNotEmpty);

    final review = ReviewController.videoGreetings(phone, phone);
    addTearDown(review.dispose);
    await review.load();
    expect(review.itemCount, greaterThan(10));
    expect(review.tickedCount, 0);
    // What is kept safe is not even shown.
    expect(review.groups.single.items.every((f) => f.guards.isEmpty), isTrue);

    await review.checkTicks();
    expect(review.tickedCount, 0);
    review.tickWhole(review.groups.single);
    expect(review.tickedCount, review.itemCount);
    await review.checkTicks();
    expect(review.tickedCount, review.itemCount);
    review
      ..untickAll(review.groups.single)
      ..tickPicks(review.groups.single);
    expect(review.tickedCount, 0);
  });

  testWidgets('without Pro, everyone can look and nothing moves', (
    tester,
  ) async {
    final phone = VideoPhone(videoState: PhotoAccess.full);
    await openVideos(tester, phone, store: FakeStore());
    await tap(tester, card);
    expect(find.text(text.reviewProNote), findsOneWidget);
    expect(find.byType(ReviewScreen), findsOneWidget);
  });
}
