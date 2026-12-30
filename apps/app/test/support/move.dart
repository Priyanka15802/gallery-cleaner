import 'package:app/l10n/app_text.dart';
import 'package:app/src/words.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/ui_kit.dart';

/// The buttons that move what is ticked: "Move to bin", or "Move 11 of 342"
/// where only some go at once. While the question is open, the last one is its
/// yes.
Finder moveButton(AppText text) {
  final some = RegExp(
    '^${RegExp.escape(text.moveSome('NUMBER', 'NUMBER')).replaceAll('NUMBER', '[0-9,]+')}\$',
  );
  return find.byWidgetPredicate(
    (w) =>
        w is KitButton &&
        (w.label == text.reviewMove || some.hasMatch(w.label)),
    description: 'the button that moves',
  );
}

/// "Move 11 of 342".
Finder moveSome(AppText text, int count, int total) => find.byWidgetPredicate(
  (w) =>
      w is KitButton &&
      w.label == text.moveSome(text.number(count), text.number(total)),
  description: 'Move $count of $total',
);

/// Presses the button to move, or the yes of the open question.
Future<void> pressMove(WidgetTester tester, AppText text) async {
  await tester.ensureVisible(moveButton(text).last);
  await tester.pumpAndSettle();
  await tester.tap(moveButton(text).last);
  await tester.pumpAndSettle();
}

/// Goes on, eleven at a time, until nothing is ticked any more.
Future<void> moveUntilDone(WidgetTester tester, AppText text) async {
  while (find.text(text.doneTitle).evaluate().isEmpty) {
    await pressMove(tester, text);
  }
}
