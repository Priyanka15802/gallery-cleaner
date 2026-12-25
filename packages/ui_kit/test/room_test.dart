import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

void main() {
  testWidgets('room for longer words is kept, never seen and never read', (
    tester,
  ) async {
    final reading = tester.ensureSemantics();
    Future<double> height(String words, List<String> room) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Center(
            child: SizedBox(width: 120, child: KitRoom(words, room: room)),
          ),
        ),
      );
      return tester.getSize(find.byType(KitRoom)).height;
    }

    const long = 'many more words than fit on one line';
    final alone = await height('few', const <String>[]);
    final kept = await height('few', const <String>[long]);
    expect(kept, greaterThan(alone));
    expect(find.text(long), findsNothing);
    expect(find.bySemanticsLabel(long), findsNothing);
    expect(find.bySemanticsLabel('few'), findsOneWidget);
    expect(await height(long, const <String>[long]), kept);
    reading.dispose();
  });
}
