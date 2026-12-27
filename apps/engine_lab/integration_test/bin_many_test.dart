import 'package:contracts/contracts.dart';
import 'package:engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'say.dart';

/// Needs at least 2,100 images from chat apps, so that the largest batch is
/// full and a second one follows.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('2,100 images move and come back', (_) async {
    const count = 2100;
    final engine = RealEngine();
    answerWith(yes: true);
    expect(await engine.requestAccess(), PhotoAccess.full);
    final ids = await engine.chatImageIds(count);
    expect(ids, hasLength(count));

    final moved = await timed('move $count', () => engine.moveToBin(ids));
    expect(moved.failedIds, isEmpty);
    expect(moved.changedIds, hasLength(count));
    expect((await engine.binState()).count, count);

    final back = await timed(
      'bring back $count',
      () => engine.restoreFromBin(ids),
    );
    expect(back.failedIds, isEmpty);
    expect(back.changedIds, hasLength(count));
    expect((await engine.binState()).count, 0);
    expect(await engine.chatImageIds(count), unorderedEquals(ids));
    await untilNobodyReadsTheScreen();
  }, timeout: const Timeout(Duration(minutes: 15)));
}
