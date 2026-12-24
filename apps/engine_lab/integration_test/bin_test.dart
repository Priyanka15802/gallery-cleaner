import 'package:contracts/contracts.dart';
import 'package:engine/engine.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'say.dart';

/// Works on the drawn test gallery. `tool/bin_on_emulator.sh` loads it and
/// answers the phone's questions.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('scan, move 100, bring them back, empty the bin', (_) async {
    final engine = RealEngine();
    answerWith(yes: true);
    expect(await engine.requestAccess(), PhotoAccess.full);

    await _scan(engine);

    final chosen = await _choose(engine, 100);
    final ids = <String>[for (final f in chosen) f.item.id];
    final bytes = chosen.fold(0, (sum, f) => sum + f.item.bytes);
    expect(ids, hasLength(100));

    answerWith(yes: false);
    final refused = await engine.moveToBin(ids);
    expect(refused.cancelledByPerson, isTrue);
    expect(refused.changedIds, isEmpty);
    expect((await engine.binState()).count, 0);

    answerWith(yes: true);
    final moved = await timed('move 100', () => engine.moveToBin(ids));
    expect(moved.changedIds, unorderedEquals(ids));
    expect(moved.failedIds, isEmpty);
    expect(moved.bytes, bytes);
    final inside = await engine.binState();
    expect((inside.count, inside.bytes), (100, bytes));
    expect(await _shown(engine), isNot(contains(isIn(ids))));

    // The app was closed and opened again.
    final later = RealEngine();
    expect((await later.binState()).count, 100);
    final back = await timed('bring back', () => later.restoreFromBin(ids));
    expect(back.changedIds, unorderedEquals(ids));
    expect((await later.binState()).count, 0);
    // The scan puts copies back into their groups.
    await _scan(later);
    expect(await _shown(later), containsAll(ids));
    expect(await later.thumbnail(ids.first), isNotNull);

    expect((await later.moveToBin(ids)).changedIds, hasLength(100));
    final emptied = await timed('empty', later.emptyBin);
    expect(emptied.changedIds, unorderedEquals(ids));
    expect(emptied.bytes, bytes);
    expect((await later.binState()).count, 0);
    expect(await later.thumbnail(ids.first), isNull);
    expect((await later.restoreFromBin(ids)).failedIds, hasLength(100));
  }, timeout: const Timeout(Duration(minutes: 20)));
}

/// Until text reading (A4) is connected, a scan on a phone ends after the copies
/// stage. That is enough to choose from. Any other error fails the test.
Future<void> _scan(RealEngine engine) async {
  Object? error;
  final before = FlutterError.onError;
  FlutterError.onError = (details) => error = details.exception;
  final ScanProgress end;
  try {
    end = await timed('scan', () => engine.scan().last);
  } finally {
    FlutterError.onError = before;
  }
  say('scan ended ${end.stage.name}, ${end.done} of ${end.total}, $error');
  if (error case UnimplementedError(:final message?)
      when message.contains('A4')) {
    return;
  }
  expect(error, isNull);
  expect(end.stage, ScanStage.done);
  expect(end.total, greaterThan(600));
}

/// Ticked ones first. Never one that is kept safe.
Future<List<Finding>> _choose(RealEngine engine, int count) async {
  final all = <Finding>[
    for (final shelf in Shelf.values)
      if (shelf != Shelf.protected)
        ...await engine.findings(shelf, limit: 1000),
  ];
  say('${all.length} may be moved');
  return <Finding>[
    ...all.where((f) => f.tickedInAdvance),
    ...all.where((f) => !f.tickedInAdvance),
  ].take(count).toList();
}

Future<Set<String>> _shown(RealEngine engine) async => <String>{
  for (final shelf in Shelf.values)
    for (final finding in await engine.findings(shelf, limit: 1000))
      finding.item.id,
};
