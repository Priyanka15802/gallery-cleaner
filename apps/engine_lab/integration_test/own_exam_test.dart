// Looks behind the engine's public face, to know which drawn image is shown.
// ignore_for_file: implementation_imports
import 'dart:math';

import 'package:contracts/contracts.dart';
import 'package:engine/engine.dart';
import 'package:engine/src/messages.g.dart';
import 'package:engine_lab/main.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import 'say.dart';

/// The drawn images that nobody would call a forward, as folder and name.
/// `tool/exam_on_emulator.sh` takes them from `testdata/labels.csv`.
final Set<String> _own = const String.fromEnvironment('OWN').split('|').toSet();

/// Takes the owner's own exam (B66) twice, tap by tap, on the drawn gallery.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('two exams, the first one in two halves', (tester) async {
    expect(_own.length, greaterThan(50));
    answerWith(yes: true);
    final engine = RealEngine();
    expect(await engine.requestAccess(), PhotoAccess.full);
    await tester.pumpWidget(LabApp(real: engine, pretend: FakeEngine()));
    final before = await _names();

    Future<void> until(Finder finder, {int seconds = 30}) async {
      final clock = Stopwatch()..start();
      while (!finder.evaluate().isNotEmpty) {
        if (clock.elapsed.inSeconds > seconds) {
          final seen = find.byType(Text).evaluate();
          fail(
            'Waited in vain for $finder. On the screen: '
            '${[for (final e in seen) (e.widget as Text).data]}',
          );
        }
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    /// Scrolls down for it on a small screen.
    Future<void> tap(String words) async {
      await until(
        find.byWidgetPredicate(
          (w) => w is Text && w.data == words || w is ScrollView,
        ),
        seconds: 60,
      );
      for (var tries = 0; tries < 20; tries++) {
        if (find.text(words).evaluate().isNotEmpty) break;
        await tester.drag(
          find.byWidgetPredicate((w) => w is ScrollView).last,
          const Offset(0, -150),
        );
        await tester.pump(const Duration(milliseconds: 300));
      }
      await until(find.text(words));
      await tester.ensureVisible(find.text(words));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.text(words));
      await tester.pump();
    }

    // The longer side of the largest picture shown.
    var largest = 0;

    /// Answers so many images as the drawn gallery's list does.
    Future<void> answer(int from, int to, int of) async {
      for (var at = from; at < to; at++) {
        await until(find.text('${at + 1} of $of'));
        final open = find.byWidgetPredicate(
          (w) => w is FilledButton && w.onPressed != null,
        );
        await until(open);
        final shown = tester.widget(find.byType(FutureBuilder<Uint8List?>));
        // The image itself is on the screen before the buttons wake up.
        expect(tester.widget<RawImage>(find.byType(RawImage)).image, isNotNull);
        final builder = shown as FutureBuilder<Uint8List?>;
        final picture = await decodeImageFromList((await builder.future)!);
        largest = max(largest, max(picture.width, picture.height));
        picture.dispose();
        final name = before[(shown.key! as ValueKey<String>).value]!;
        await tester.tap(
          find.text(_own.contains(name) ? 'Mine, stays' : 'Forward, can go'),
        );
        await tester.pump();
      }
    }

    Future<ExamReport> check(int count) async {
      await until(find.text('Copy the numbers'));
      final report = await engine.ownExam.report();
      say('\n$report');
      expect(report.images, hasLength(count));
      expect(find.textContaining('$report'), findsOneWidget);
      // Each heading's six places add up to it, and the headings to the exam.
      final numbers = [
        for (final line in '$report'.split('\n'))
          int.tryParse(line.split(': ').last),
      ];
      final lines = '$report'.split('\n');
      var sum = 0;
      for (final heading in ['Forwards: ', 'My own: ', "Can't say: "]) {
        final at = lines.indexWhere((line) => line.startsWith(heading));
        sum += numbers[at]!;
        if (heading.startsWith('Can')) continue;
        expect(
          [for (var i = 1; i <= 6; i++) numbers[at + i]!]
              .reduce((a, b) => a + b),
          numbers[at],
        );
      }
      expect(sum, count);
      // No bill, ticket or photo of the drawn gallery is ticked.
      expect(
        report
            .of(ExamAnswer.mine)
            .where((image) => image.place == ExamPlace.ticked),
        isEmpty,
      );
      expect(
        report
            .of(ExamAnswer.forward)
            .where((image) => image.place == ExamPlace.ticked),
        isNotEmpty,
      );
      return report;
    }

    await tap('My own exam');
    await until(find.text('Which days?'), seconds: 60);
    await tap('The week of Diwali 2026');
    await tap('Start');
    // The search also says how many of how many, so not that.
    await until(find.text('Mine, stays'), seconds: 300);
    final diwali = (await engine.ownExam.open())!.ids.length;
    say('$diwali images from the week of Diwali');
    expect(diwali, greaterThan(20));
    await answer(0, 10, diwali);
    // Long enough for a picture of the screen.
    await until(find.byType(RawImage));
    await tester.pump();
    await Future<void>.delayed(const Duration(seconds: 12));
    // Leaves in the middle and comes back.
    await until(find.text('11 of $diwali'));
    await tester.pageBack();
    await tester.pump(const Duration(seconds: 1));
    await tap('My own exam');
    await until(find.textContaining('10 of $diwali answered'));
    await tap('Go on');
    await until(find.text('Mine, stays'), seconds: 120);
    await answer(10, diwali, diwali);
    final first = await check(diwali);
    expect(first.days, 'the week of Diwali 2026');

    // Large enough to read, which Android's previews were not.
    say('The largest picture shown: $largest pixels');
    expect(largest, greaterThan(900));

    await tap('Erase it and begin a new exam');
    await tap('Erase');
    await until(find.text('Which days?'), seconds: 60);
    await tap('The last seven days');
    await tap('Start');
    await until(find.text('Mine, stays'), seconds: 600);
    await answer(0, 100, 100);
    final second = await check(100);
    expect(second.found, greaterThan(100));

    // It moved, deleted and changed nothing.
    expect(await _names(), before);
    expect((await engine.binState()).count, 0);
    await untilNobodyReadsTheScreen();
  }, timeout: const Timeout(Duration(minutes: 25)));
}

Future<Map<String, String>> _names() async => <String, String>{
  for (final row in await PhoneApi().listImages(null, 5000))
    '${row.id}': '${row.folder}${row.name}',
};
