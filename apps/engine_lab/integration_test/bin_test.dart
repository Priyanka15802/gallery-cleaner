import 'package:contracts/contracts.dart';
import 'package:engine/engine.dart';
import 'package:engine/src/bin/bin_messages.g.dart';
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

    // `closed_screen` moved these, and that app was then taken off the phone.
    final earlier = await BinApi().allInside();
    say('in the bin from before: ${[for (final r in earlier) r.name]}');
    expect(earlier, isNotEmpty);
    expect(earlier.map((r) => r.folder), everyElement(isNotEmpty));
    expect(earlier.map((r) => r.addedAtSeconds), everyElement(isPositive));

    await _scan(engine);

    // The words were read, and what they say was understood.
    expect(await engine.findings(Shelf.goodMorning), isNotEmpty);
    expect(await engine.findings(Shelf.festivals), isNotEmpty);

    // Asked for whole shelves, the engine compares its notes with the phone. In
    // no other app has anything changed, so every image is still there.
    final all = await _shown(engine);
    final compared = await timed(
      'compare ${all.length} with the phone',
      () => _shown(engine, limit: 1 << 30),
    );
    expect(compared, all);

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
    expect([
      for (final row in await BinApi().allInside()) '${row.id}',
    ], containsAll(ids));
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
    await untilNobodyReadsTheScreen();
  }, timeout: const Timeout(Duration(minutes: 40)));
}

/// Opens and reads every image that no earlier scan has finished.
Future<void> _scan(RealEngine engine) async {
  final end = await timed('scan', () => engine.scan().last);
  say('scan ended ${end.stage.name}, ${end.done} of ${end.total}');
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

Future<Set<String>> _shown(RealEngine engine, {int limit = 1000}) async =>
    <String>{
      for (final shelf in Shelf.values)
        for (final finding in await engine.findings(shelf, limit: limit))
          finding.item.id,
    };
