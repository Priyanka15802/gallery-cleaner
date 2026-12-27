import 'package:contracts/contracts.dart';
import 'package:engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'say.dart';

/// `tool/bin_on_emulator.sh` puts six videos on the phone and answers its
/// questions.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('videos: list, find the copy, bin it and bring it back', (
    _,
  ) async {
    final engine = RealEngine();
    answerWith(yes: true);
    expect(await engine.requestAccess(), PhotoAccess.full);
    say('videos before asking: ${(await engine.videoAccess()).name}');
    expect(await engine.requestVideoAccess(), PhotoAccess.full);

    final end = await timed('scan', () => engine.scanVideos().last);
    expect(end.stage, ScanStage.done);
    expect((end.done, end.total, end.foundCount), (6, 6, 1));

    final all = await engine.videos();
    for (final f in all) {
      say(
        '${f.item.id} ${f.item.source.name} ${f.item.bytes} '
        '${f.item.width}x${f.item.height} ${f.shelf.name}',
      );
    }
    expect(all, hasLength(6));
    expect(all.first.item.source, MediaSource.whatsapp);
    expect(all.first.item.bytes, greaterThan(900000));
    expect(all.every((f) => f.item.width == 320), isTrue);
    expect(all.where((f) => f.shelf == Shelf.copies), hasLength(2));
    final own = all.where((f) => f.item.source == MediaSource.camera);
    expect(own.map((f) => f.shelf), [Shelf.protected, Shelf.protected]);
    expect(await engine.thumbnail(all.first.item.id), isNotNull);

    final copy = all.singleWhere((f) => f.tickedInAdvance).item;
    // An image and a video in one question.
    final image = (await engine.chatImageIds(1)).single;
    final ids = [copy.id, image];
    final moved = await engine.moveToBin(ids);
    expect(moved.changedIds, unorderedEquals(ids));
    expect((await engine.binState()).count, 2);
    expect(await engine.videos(), hasLength(5));

    final later = RealEngine();
    final back = await later.restoreFromBin(ids);
    expect(back.changedIds, unorderedEquals(ids));
    expect(await later.videos(), hasLength(6));

    expect((await later.moveToBin([copy.id])).changedIds, [copy.id]);
    final emptied = await later.emptyBin();
    expect(emptied.changedIds, [copy.id]);
    expect(emptied.bytes, copy.bytes);
    expect((await later.scanVideos().last).total, 5);
    expect((await later.videos()).where((f) => f.tickedInAdvance), isEmpty);
    await untilNobodyReadsTheScreen();
  }, timeout: const Timeout(Duration(minutes: 5)));
}
