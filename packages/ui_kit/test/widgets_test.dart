import 'package:flutter/foundation.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

Widget host(
  Widget child, {
  double textScale = 1,
  bool still = false,
  Brightness brightness = Brightness.light,
}) => MaterialApp(
  theme: kitTheme(brightness),
  builder: (context, page) => MediaQuery(
    data: MediaQuery.of(context).copyWith(
      textScaler: TextScaler.linear(textScale),
      disableAnimations: still,
    ),
    child: page!,
  ),
  home: Scaffold(body: SingleChildScrollView(child: child)),
);

void main() {
  setUpAll(() async {
    final font = FontLoader('packages/ui_kit/Anek')
      ..addFont(rootBundle.load('fonts/Anek-Devanagari-Latin.ttf'));
    await font.load();
  });

  testWidgets('a button works, waits and rests', (tester) async {
    var presses = 0;
    Future<void> show({bool busy = false, bool active = true}) =>
        tester.pumpWidget(
          host(
            KitButton(
              label: 'Go',
              busy: busy,
              onPressed: active ? () => presses++ : null,
            ),
          ),
        );
    await show();
    await tester.tap(find.text('Go'));
    expect(presses, 1);
    await show(busy: true);
    await tester.tap(find.text('Go'));
    await show(active: false);
    await tester.tap(find.text('Go'));
    expect(presses, 1);
  });

  testWidgets('an image tile says its state and answers tap and hold', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    var taps = 0;
    var holds = 0;
    Widget tile({required bool ticked, bool safe = false}) => host(
      SizedBox(
        width: 120,
        child: ImageTile(
          image: const SizedBox.expand(),
          ticked: ticked,
          semanticLabel: 'Greeting',
          onTap: safe ? null : () => taps++,
          onHold: () => holds++,
          holdLabel: 'See it larger',
        ),
      ),
    );
    await tester.pumpWidget(tile(ticked: true));
    expect(
      tester.getSemantics(find.byType(ImageTile)),
      isSemantics(
        label: 'Greeting',
        isChecked: true,
        // Otherwise VoiceOver says that it is dimmed.
        isEnabled: true,
        hasTapAction: true,
        hasLongPressAction: true,
        customActions: const [CustomSemanticsAction(label: 'See it larger')],
      ),
    );
    await tester.tap(find.byType(ImageTile));
    await tester.longPress(find.byType(ImageTile));
    expect((taps, holds), (1, 1));
    // The magnifier does the same as holding, and leaves the tick alone.
    await tester.tapAt(
      tester.getBottomRight(find.byType(ImageTile)) - const Offset(16, 16),
    );
    expect((taps, holds), (1, 2));
    holds = 1;

    await tester.pumpWidget(tile(ticked: false, safe: true));
    await tester.pumpAndSettle();
    expect(
      tester.getSemantics(find.byType(ImageTile)),
      isSemantics(hasCheckedState: false, isButton: true, hasTapAction: true),
    );
    // Nothing to tick, so a tap opens the large view.
    await tester.tap(find.byType(ImageTile));
    expect((taps, holds), (1, 2));
    expect(find.byIcon(Icons.check_rounded), findsNothing);
    expect(find.byIcon(Icons.zoom_in_rounded), findsNothing);
    handle.dispose();
  });

  testWidgets('a tick and a hold can be felt, a safe image only by a hold', (
    tester,
  ) async {
    final felt = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'HapticFeedback.vibrate') felt.add(call.arguments);
        return null;
      },
    );
    Widget tile({required bool safe}) => host(
      ImageTile(
        image: const SizedBox.expand(),
        ticked: false,
        semanticLabel: 'Greeting',
        onTap: safe ? null : () {},
        onHold: () {},
      ),
    );
    await tester.pumpWidget(tile(safe: false));
    await tester.tap(find.byType(ImageTile));
    await tester.longPress(find.byType(ImageTile));
    expect(felt, [
      'HapticFeedbackType.selectionClick',
      'HapticFeedbackType.mediumImpact',
    ]);
    felt.clear();
    await tester.pumpWidget(tile(safe: true));
    await tester.tap(find.byType(ImageTile));
    expect(felt, isEmpty);
  });

  testWidgets('less movement means none at all', (tester) async {
    Widget page({required bool ticked}) => host(
      Column(
        children: [
          CalmNote(
            icon: Icons.photo_outlined,
            title: 'Nothing here',
            action: KitButton(label: 'Back', onPressed: () {}),
          ),
          ImageTile(
            image: const SizedBox.expand(),
            ticked: ticked,
            semanticLabel: 'Greeting',
            onTap: () {},
          ),
        ],
      ),
      still: true,
    );
    await tester.pumpWidget(page(ticked: false));
    await tester.pump();
    expect(tester.hasRunningAnimations, isFalse);
    await tester.pumpWidget(page(ticked: true));
    await tester.pump();
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('a calm note is read aloud in one go when it appears', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      host(
        const CalmNote(
          icon: Icons.photo_outlined,
          title: 'Nothing here',
          message: 'Come back later.',
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      tester.getSemantics(find.text('Nothing here')),
      isSemantics(label: 'Nothing here\nCome back later.', isLiveRegion: true),
    );
    handle.dispose();
  });

  testWidgets('a shelf is spoken as one button', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      host(
        ShelfTile(
          title: 'Quotes',
          detail: '3 images',
          mark: 'Pro',
          onTap: () {},
        ),
      ),
    );
    expect(
      tester.getSemantics(find.byType(ShelfTile)),
      isSemantics(
        label: 'Quotes\nPro\n3 images',
        isButton: true,
        hasTapAction: true,
      ),
    );
    handle.dispose();
  });

  testWidgets('progress is spoken as a number, or not at all', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(host(const KitProgress(label: 'Look', value: 0.4)));
    expect(
      tester.getSemantics(find.byType(KitProgress)),
      isSemantics(label: 'Look', value: '40%'),
    );
    await tester.pumpWidget(
      host(const KitProgress(label: 'Look'), still: true),
    );
    await tester.pumpAndSettle();
    expect(
      tester.getSemantics(find.byType(KitProgress)),
      isSemantics(label: 'Look', value: ''),
    );
    handle.dispose();
  });

  testWidgets('a sheet opens and gives back the answer', (tester) async {
    bool? answer;
    await tester.pumpWidget(
      host(
        Builder(
          builder: (context) => KitButton(
            label: 'Open',
            onPressed: () async => answer = await showKitSheet<bool>(
              context,
              title: 'Title',
              actions: (context) => [
                KitButton(
                  label: 'Yes',
                  onPressed: () => Navigator.pop(context, true),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Yes'));
    await tester.pumpAndSettle();
    expect(answer, isTrue);
  });

  for (final brightness in Brightness.values) {
    testWidgets('nothing is cut off at double text, ${brightness.name}', (
      tester,
    ) async {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(320, 640);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        host(
          Column(
            children: [
              KitButton(
                label: '214 तस्वीरें बिन में डालें? 30 दिन तक वापस ला सकते हैं',
                icon: Icons.delete_outline_rounded,
                onPressed: () {},
              ),
              ShelfTile(
                title: 'Birthdays and anniversaries',
                detail: '1,204 images, 310 MB',
                note: 'We never tick these for you.',
                mark: 'Pro',
                pictures: const [SizedBox(), SizedBox()],
                onTap: () {},
              ),
              CalmNote(
                icon: Icons.photo_outlined,
                title: 'यहाँ कोई फ़ॉरवर्ड नहीं है',
                message: 'आपकी गैलरी साफ़ है।',
                action: KitButton(label: 'फिर देखें', onPressed: () {}),
              ),
              const KitProgress(label: 'सुप्रभात और शुभ रात्रि', value: 0.5),
              KitSheet(
                title: 'Move 214 images to the bin?',
                message: 'You can bring them back for 30 days.',
                actions: [KitButton(label: 'Not now', onPressed: () {})],
              ),
            ],
          ),
          textScale: 2,
          brightness: brightness,
        ),
      );
      expect(tester.takeException(), isNull);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    });
  }

  test('the font licence is on the licence page', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    addKitLicences();
    final entries = await LicenseRegistry.licenses.toList();
    expect(entries.expand((e) => e.packages), contains('Anek'));
  });
}
