import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/ui_kit.dart';

Widget _lens({
  double speed = 0,
  int fed = 0,
  bool less = false,
  bool tired = false,
}) => MediaQuery(
  data: MediaQueryData(disableAnimations: less),
  child: KitStill(
    tired: tired,
    child: Center(
      child: KitLens(speed: speed, fed: fed),
    ),
  ),
);

/// Frames as a phone shows them, sixty a second.
Future<void> _frames(WidgetTester tester, double seconds) async {
  for (var i = 0; i < seconds * 60; i++) {
    await tester.pump(const Duration(microseconds: 16667));
  }
}

bool _asksForFrames(WidgetTester tester) =>
    tester.binding.transientCallbackCount > 0;

void main() {
  testWidgets('turns while the search runs, and rests within a second', (
    tester,
  ) async {
    await tester.pumpWidget(_lens(speed: 1));
    await tester.pump(const Duration(milliseconds: 100));
    expect(_asksForFrames(tester), isTrue);

    await tester.pumpWidget(_lens());
    await _frames(tester, 1);
    expect(
      _asksForFrames(tester),
      isFalse,
      reason: 'a lens at rest costs no frames',
    );
  });

  testWidgets('cards that go in leave again', (tester) async {
    await tester.pumpWidget(_lens());
    await tester.pumpWidget(_lens(fed: 400));
    expect(_asksForFrames(tester), isTrue);
    // At most five go in, one each fifth of a second, and each stays 1.4 s.
    await _frames(tester, 2.5);
    expect(_asksForFrames(tester), isFalse);
  });

  for (final (name, less, tired) in <(String, bool, bool)>[
    ('less movement', true, false),
    ('a low battery or a warm phone', false, true),
  ]) {
    testWidgets('stands still with $name', (tester) async {
      await tester.pumpWidget(
        _lens(speed: 1, fed: 50, less: less, tired: tired),
      );
      await tester.pumpWidget(
        _lens(speed: 1, fed: 80, less: less, tired: tired),
      );
      expect(_asksForFrames(tester), isFalse);
      expect(find.byType(KitLens), findsOneWidget);
    });
  }

  testWidgets('stops at once when the phone gets tired', (tester) async {
    await tester.pumpWidget(_lens(speed: 1));
    await tester.pump(const Duration(milliseconds: 50));
    expect(_asksForFrames(tester), isTrue);
    await tester.pumpWidget(_lens(speed: 1, tired: true));
    expect(_asksForFrames(tester), isFalse);
  });

  testWidgets('screen readers skip it, and it keeps its size', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(_lens(speed: 1, fed: 10));
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.getSize(find.byType(KitLens)), const Size(36, 36));
    final root =
        tester.binding.pipelineOwner.semanticsOwner!.rootSemanticsNode!;
    var nodes = 0;
    root.visitChildren((node) {
      nodes++;
      return true;
    });
    expect(nodes, 0);
    semantics.dispose();
  });
}
