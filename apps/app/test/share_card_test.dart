import 'dart:io';

import 'package:app/l10n/app_text.dart';
import 'package:app/src/app.dart';
import 'package:app/src/pretend_gallery.dart';
import 'package:app/src/state/phone_notes.dart';
import 'package:contracts/contracts.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

/// Where the phone's share sheet is asked for.
const MethodChannel channel = MethodChannel('dev.fluttercommunity.plus/share');

late AppText text;

/// Opens Done as if [moved] images had just gone to the bin.
Future<void> openDone(WidgetTester tester, int moved) async {
  tester.view
    ..physicalSize = const Size(360, 740)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  text = await AppText.delegate.load(const Locale('en'));
  await tester.pumpWidget(
    GalleryApp(
      engine: PretendGallery(
        count: 300,
        tick: Duration.zero,
        startAccess: PhotoAccess.full,
      ),
      store: FakeStore(),
      notes: await _proWasShown(),
      locale: const Locale('en'),
    ),
  );
  await tester.pumpAndSettle();
  tester
      .state<NavigatorState>(find.byType(Navigator))
      .pushNamed(
        '/done',
        arguments: BinResult(
          changedIds: <String>[for (var i = 0; i < moved; i++) '$i'],
          failedIds: const <String>[],
          bytes: 1000,
        ),
      )
      .ignore();
  await tester.pumpAndSettle();
}

Finder button(String label) => find.widgetWithText(KitButton, label);

/// Without the card about Pro, which goes first.
Future<PhoneNotes> _proWasShown() async {
  final notes = MemoryNotes();
  await notes.write('pro_card_shown', 'yes');
  return notes;
}

Future<void> openCard(WidgetTester tester) async {
  await tester.ensureVisible(button(text.shareOffer));
  await tester.tap(button(text.shareOffer));
  await tester.pumpAndSettle();
}

/// Taps Share and waits, because files and pictures need real time.
Future<void> share(WidgetTester tester) async {
  await tester.ensureVisible(button(text.shareNow));
  await tester.pumpAndSettle();
  await tester.tap(button(text.shareNow));
  await tester.pump();
  for (var i = 0; i < 200; i++) {
    if (!tester.widget<KitButton>(button(text.shareNow)).busy) break;
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump();
  }
  await tester.pumpAndSettle();
  expect(tester.widget<KitButton>(button(text.shareNow)).busy, isFalse);
}

void main() {
  void phone(WidgetTester tester, Future<Object?> Function(MethodCall) answer) {
    final messenger = tester.binding.defaultBinaryMessenger
      ..setMockMethodCallHandler(channel, answer);
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
  }

  testWidgets('Share opens the share sheet with the card, and only then', (
    tester,
  ) async {
    final asked = <Map<Object?, Object?>>[];
    (int, int)? size;
    phone(tester, (call) async {
      asked.add(call.arguments as Map<Object?, Object?>);
      final path = (asked.last['paths']! as List<Object?>).single! as String;
      final png = File(path).readAsBytesSync();
      final numbers = ByteData.sublistView(png);
      size = (numbers.getUint32(16), numbers.getUint32(20));
      return 'somewhere';
    });
    await openDone(tester, 214);
    await openCard(tester);
    expect(
      find.bySemanticsLabel(RegExp('214 images cleared out of my gallery')),
      findsOneWidget,
    );
    expect(asked, isEmpty);

    await share(tester);
    expect(asked, hasLength(1));
    expect(asked.single['mimeTypes'], <String>['image/png']);
    expect(asked.single['excludedCupertinoActivities'], <String>[
      'saveToCameraRoll',
    ]);
    expect(size, (1080, 1350));
    expect(find.text(text.shareFailed), findsNothing);
    // Nothing stays behind.
    final path = (asked.single['paths']! as List<Object?>).single! as String;
    expect(File(path).existsSync(), isFalse);
  });

  testWidgets('says so when the share sheet does not open', (tester) async {
    phone(tester, (_) async => throw PlatformException(code: 'no'));
    await openDone(tester, 1);
    await openCard(tester);
    await share(tester);
    expect(find.text(text.shareFailed), findsOneWidget);
  });

  testWidgets('no card is offered when nothing was moved', (tester) async {
    await openDone(tester, 0);
    expect(find.text(text.doneTitle), findsOneWidget);
    expect(button(text.shareOffer), findsNothing);
  });
}
