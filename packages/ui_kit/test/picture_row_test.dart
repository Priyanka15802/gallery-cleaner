import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

void main() {
  Widget row(List<int> pictures, {bool still = false}) => MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(disableAnimations: still),
      child: Center(
        child: SizedBox(
          width: 324,
          child: KitPictureRow(<Widget>[
            for (final i in pictures) SizedBox(key: ValueKey<int>(i)),
          ]),
        ),
      ),
    ),
  );

  double left(WidgetTester tester, int i) =>
      tester.getTopLeft(find.byKey(ValueKey<int>(i)).last).dx -
      tester.getTopLeft(find.byType(KitPictureRow)).dx;

  testWidgets('a new picture slides in and the last one leaves', (
    tester,
  ) async {
    await tester.pumpWidget(row(<int>[1, 2, 3, 4]));
    expect(tester.hasRunningAnimations, isFalse);
    expect(left(tester, 1), 0);

    await tester.pumpWidget(row(<int>[5, 1, 2, 3]));
    await tester.pump(const Duration(milliseconds: 50));
    expect(left(tester, 5), lessThan(0));
    expect(find.byKey(const ValueKey<int>(4)), findsWidgets);
    // Nothing is drawn beside the row.
    expect(
      find.descendant(
        of: find.byType(KitPictureRow),
        matching: find.byWidgetPredicate(
          (w) => w is ClipRect && w.clipBehavior == Clip.hardEdge,
        ),
      ),
      findsOneWidget,
    );

    await tester.pumpAndSettle();
    expect(left(tester, 5), 0);
    expect(left(tester, 3), closeTo(3 * (75 + 8), 1));
    expect(find.byKey(const ValueKey<int>(4)), findsNothing);
  });

  testWidgets('nothing moves for people who want less movement', (
    tester,
  ) async {
    await tester.pumpWidget(row(<int>[1, 2, 3, 4], still: true));
    await tester.pumpWidget(row(<int>[5, 1, 2, 3], still: true));
    await tester.pump();
    expect(left(tester, 5), 0);
    expect(find.byKey(const ValueKey<int>(4)), findsNothing);
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('a count runs up to the new number', (tester) async {
    Widget count(int n) => MaterialApp(
      home: KitCountUp(n, builder: (_, n) => Text('$n')),
    );
    await tester.pumpWidget(count(10));
    expect(find.text('10'), findsOneWidget);
    await tester.pumpWidget(count(90));
    await tester.pump(const Duration(milliseconds: 60));
    expect(find.text('10'), findsNothing);
    expect(find.text('90'), findsNothing);
    await tester.pumpAndSettle();
    expect(find.text('90'), findsOneWidget);
  });
}
