import 'dart:async';
import 'dart:math';

import 'package:contracts/contracts.dart';
import 'package:engine/engine.dart';
import 'package:engine_lab/exam_page.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  late _Exam exam;

  /// The images whose own files the phone was asked for.
  late List<Object?> asked;

  Future<void> open(WidgetTester tester, {ExamPaper? paper}) async {
    // A Galaxy M31, in logical pixels.
    tester.view.physicalSize = const Size(411, 914);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    exam = _Exam(paper);
    asked = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('lab/image'),
      (call) async {
        asked.add((call.arguments as Map<Object?, Object?>)['id']);
        // Half of the time it fails, and the preview is shown instead.
        return asked.length.isOdd
            ? null
            : throw PlatformException(code: 'gone');
      },
    );
    await tester.pumpWidget(MaterialApp(home: ExamPage(engine: _Engine(exam))));
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String words) async {
    await tester.ensureVisible(find.text(words));
    await tester.tap(find.text(words));
    // Unpacking an image takes real time.
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 20));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 5)),
      );
    }
    await tester.pumpAndSettle();
  }

  testWidgets('from the days to the copied numbers', (tester) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map<Object?, Object?>)['text'] as String?;
        }
        return null;
      },
    );
    await open(tester);
    expect(find.text('7 images from chats'), findsNWidgets(3));
    await tester.tap(find.text('Start'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(exam.begun, isNull, reason: 'no days are chosen yet');
    await tap(tester, 'The last seven days');
    await tap(tester, '200');
    await tap(tester, 'Start');
    expect(exam.begun, ('the last seven days', 200));

    expect(find.text('1 of 3'), findsOneWidget);
    // The image itself is there, not only its place.
    expect(tester.widget<RawImage>(find.byType(RawImage)).image, isNotNull);
    expect(asked, <String>['a', 'b']);
    for (final word in ['ticked', 'shelf', 'Engine', 'engine']) {
      expect(find.textContaining(word), findsNothing);
    }
    await tap(tester, 'Mine, stays');
    expect(find.text('2 of 3'), findsOneWidget);
    await tap(tester, 'One back');
    expect(find.text('1 of 3'), findsOneWidget);
    await tap(tester, 'Forward, can go');
    await tap(tester, 'Mine, stays');
    await tap(tester, "Can't say");
    expect(exam.paper!.answerTo('a'), ExamAnswer.forward);
    expect(exam.paper!.answerTo('b'), ExamAnswer.mine);
    expect(exam.paper!.answerTo('c'), ExamAnswer.cantSay);

    expect(find.text('Finished'), findsOneWidget);
    await tap(tester, 'Copy the numbers');
    expect(copied, startsWith('My own exam on Test phone'));
    expect(copied, endsWith('${await exam.report()}'));
    expect(find.text('Where you and the engine disagree: 1'), findsOneWidget);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(find.text('Engine: ticked'), findsOneWidget);
    expect(find.text('You: mine'), findsOneWidget);
  });

  testWidgets('half an exam goes on where it was', (tester) async {
    await open(tester, paper: _paper()..answers['a'] = ExamAnswer.forward);
    expect(find.textContaining('1 of 3 answered'), findsOneWidget);
    await tap(tester, 'Go on');
    expect(find.text('2 of 3'), findsOneWidget);
    await tap(tester, 'Numbers');
    expect(find.text('So far'), findsOneWidget);
    await tap(tester, 'Go on answering');
    expect(find.text('2 of 3'), findsOneWidget);
  });

  testWidgets('a new exam asks before it erases the last one', (tester) async {
    await open(tester, paper: _paper());
    await tap(tester, 'Erase it and begin a new exam');
    await tap(tester, 'Keep it');
    expect(exam.erased, isFalse);
    await tap(tester, 'Erase it and begin a new exam');
    await tap(tester, 'Erase');
    expect(exam.erased, isTrue);
    expect(find.text('Which days?'), findsOneWidget);
  });

  testWidgets('large letters fit on a narrow phone', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await open(tester, paper: _paper());
    tester.view.physicalSize = const Size(360, 640);
    await tap(tester, 'Go on');
    expect(find.text('Forward, can go'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a slow phone says how far it is from the first moment on', (
    tester,
  ) async {
    await open(tester, paper: _paper());
    final slow = exam.slow = StreamController<ScanProgress>();
    await tester.tap(find.text('Go on'));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Looking at image 1 of 3'), findsOneWidget);
    slow.add(
      const ScanProgress(
        stage: ScanStage.listing,
        done: 1,
        total: 3,
        foundCount: 0,
        foundBytes: 0,
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(find.text('Looking at image 2 of 3'), findsOneWidget);
  });

  testWidgets('the list says how many images it has named so far', (
    tester,
  ) async {
    exam = _Exam(null)..listing = Completer<void>();
    await tester.pumpWidget(MaterialApp(home: ExamPage(engine: _Engine(exam))));
    await tester.pump();
    await tester.pump();
    expect(find.text('Listing your images, 1240 so far'), findsOneWidget);
  });

  testWidgets('a search that fails says so and keeps the answers', (
    tester,
  ) async {
    await open(tester, paper: _paper());
    exam.end = ScanStage.failed;
    await tap(tester, 'Go on');
    expect(find.textContaining('Your answers are safe'), findsOneWidget);
    expect(find.text('Go on'), findsOneWidget);
  });
}

ExamPaper _paper() => ExamPaper(
  days: 'the last seven days',
  found: 7,
  sizes: <String, int>{'a': 1, 'b': 2, 'c': 3},
  answers: <String, ExamAnswer>{},
);

class _Engine extends RealEngine {
  _Engine(this.exam);

  final _Exam exam;

  @override
  OwnExam get ownExam => exam;

  @override
  Future<PhotoAccess> requestAccess() async => PhotoAccess.full;

  @override
  Future<String> describePhone() async => 'Test phone';

  @override
  Future<Uint8List?> thumbnail(String id, {int size = 256}) =>
      FakeEngine(count: 3, tick: Duration.zero).thumbnail('fake-1', size: size);
}

class _Exam implements OwnExam {
  _Exam(this.paper);

  ExamPaper? paper;
  (String, int)? begun;
  bool erased = false;
  ScanStage end = ScanStage.done;

  @override
  Future<ExamPaper?> open() async => paper;

  @override
  Future<void> list({void Function(int seen)? onSeen}) async {
    onSeen?.call(1240);
    await listing?.future;
  }

  @override
  int count(ExamDays days) => 7;

  @override
  Future<ExamPaper> begin(ExamDays days, int most, {Random? random}) async {
    begun = (days.label, most);
    return paper = _paper();
  }

  /// Not null for a phone that has nothing to say yet.
  Completer<void>? listing;
  StreamController<ScanProgress>? slow;

  @override
  Stream<ScanProgress> search() =>
      slow?.stream ??
      Stream<ScanProgress>.value(
        ScanProgress(
          stage: end,
          done: 3,
          total: 3,
          foundCount: 0,
          foundBytes: 0,
        ),
      );

  @override
  Future<void> answer(String id, ExamAnswer answer) async =>
      paper!.answers[id] = answer;

  @override
  Future<ExamReport> report() async => ExamReport(
    days: paper!.days,
    rules: 16,
    found: 7,
    drawn: 3,
    gone: 0,
    images: <ExamImage>[
      for (final id in paper!.ids)
        if (paper!.answerTo(id) case final answer?)
          ExamImage(id: id, answer: answer, place: ExamPlace.ticked),
    ],
  );

  @override
  Future<void> erase() async {
    erased = true;
    paper = null;
  }

  @override
  void stop() {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
