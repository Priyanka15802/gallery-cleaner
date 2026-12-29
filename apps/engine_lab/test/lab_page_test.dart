import 'package:contracts/contracts.dart';
import 'package:engine/engine.dart';
import 'package:engine_lab/describe.dart';
import 'package:engine_lab/exam_page.dart';
import 'package:engine_lab/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<void> open(WidgetTester tester, {EngineApi? real}) async {
    tester.view.physicalSize = const Size(1200, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      LabApp(
        real: real ?? RealEngine(),
        pretend: FakeEngine(count: 200, tick: Duration.zero),
      ),
    );
  }

  Future<void> press(WidgetTester tester, String button) async {
    await tester.tap(find.widgetWithText(FilledButton, button));
    await tester.pumpAndSettle();
  }

  testWidgets('there is a button for every call in the contract', (
    tester,
  ) async {
    await open(tester);
    for (final call in <String>[
      'access',
      'requestAccess',
      'openSystemSettings',
      'scan',
      'cancelScan',
      'shelves',
      'festivals',
      'findings',
      'thumbnail',
      'moveToBin',
      'restoreFromBin',
      'binState',
      'emptyBin',
      'keep',
      'wipeAppData',
    ]) {
      expect(find.widgetWithText(FilledButton, call), findsOneWidget);
    }
  });

  testWidgets('my own exam has a button at the top', (tester) async {
    await open(tester);
    await tester.tap(find.text('My own exam'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(ExamPage), findsOneWidget);
  });

  testWidgets('images by source, with a button and in plain lines', (
    tester,
  ) async {
    await open(tester);
    expect(find.widgetWithText(FilledButton, 'countBySource'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'imagesBySource'), findsOneWidget);
    expect(
      describe({MediaSource.camera: 2, MediaSource.whatsapp: 40}),
      '42 images\nwhatsapp: 40\ncamera: 2',
    );
  });

  testWidgets('a call that fails says so, with its time', (tester) async {
    await open(tester, real: _Broken());
    await press(tester, 'binState');
    expect(find.textContaining('The phone did not answer'), findsOneWidget);
    expect(
      find.textContaining(RegExp(r'^binState, [\d.]+ ms$')),
      findsOneWidget,
    );
  });

  testWidgets('scan, find, bin and restore with the pretend engine', (
    tester,
  ) async {
    await open(tester);
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    await press(tester, 'moveToBin');
    expect(find.textContaining('Type an id first'), findsOneWidget);
    await press(tester, 'requestAccess');
    expect(find.text('full'), findsOneWidget);
    await press(tester, 'scan');
    expect(find.textContaining('done: 200 of 200'), findsOneWidget);
    await press(tester, 'findings');
    await press(tester, 'moveToBin');
    expect(find.textContaining('changed 3, failed 0'), findsOneWidget);
    await press(tester, 'binState');
    expect(find.textContaining('3 in the bin'), findsOneWidget);
    await press(tester, 'restoreFromBin');
    expect(find.textContaining('changed 3, failed 0'), findsNWidgets(2));
  });
}

class _Broken extends FakeEngine {
  @override
  Future<BinState> binState() => throw StateError('The phone did not answer');
}
