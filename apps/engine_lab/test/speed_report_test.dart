import 'package:contracts/contracts.dart';
import 'package:engine_lab/speed_report.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  ScanProgress at(ScanStage stage, int done, {int found = 0}) => ScanProgress(
    stage: stage,
    done: done,
    total: 5000,
    foundCount: found,
    foundBytes: 0,
  );

  SpeedReport report({required int whatsapp}) => SpeedReport()
    ..phone = 'Test phone, Android 14'
    ..build = 'Release build'
    ..counts = {
      MediaSource.whatsapp: whatsapp,
      MediaSource.camera: 1000,
      MediaSource.other: 4000 - whatsapp,
    }
    ..steps.addAll([
      (at: const Duration(seconds: 1), progress: at(ScanStage.listing, 1000)),
      (at: const Duration(seconds: 2), progress: at(ScanStage.copies, 1000)),
      (
        at: const Duration(seconds: 102),
        progress: at(ScanStage.reading, 2000, found: 5),
      ),
      (at: const Duration(seconds: 302), progress: at(ScanStage.reading, 4000)),
      (at: const Duration(seconds: 402), progress: at(ScanStage.done, 5000)),
    ]);

  test('camera photos do not count as read', () {
    final text = '${report(whatsapp: 3500)}';
    expect(
      text,
      contains('3000 chat images read after 5 min 2 s (target 5 min)'),
    );
    expect(text, contains('First ticked image: 1 min 42 s'));
    expect(text, contains('Ended: done, 5000 of 5000 after 6 min 42 s'));
    expect(text, contains('First shelf: none'));
    expect(text, isNot(contains('NOT VALID')));
  });

  test('when the list was complete', () {
    final whole = report(whatsapp: 10);
    expect('$whole', contains('List complete: 2.0 s, 5000 images'));
    whole.steps
      ..removeRange(1, whole.steps.length)
      ..add((
        at: const Duration(seconds: 70),
        progress: at(ScanStage.cancelled, 1000),
      ));
    expect('$whole', contains('List complete: no, 5000 images after 1.0 s'));
  });

  test('when the first 50 images were ticked', () {
    expect('${report(whatsapp: 1000)}', contains('50 ticked images: none'));
    final more = report(whatsapp: 1000)
      ..steps.insertAll(3, [
        (
          at: const Duration(seconds: 130),
          progress: at(ScanStage.reading, 2100, found: 49),
        ),
        (
          at: const Duration(seconds: 134),
          progress: at(ScanStage.reading, 2108, found: 52),
        ),
      ]);
    expect('$more', contains('First 50 ticked images: 2 min 14 s'));
  });

  test('why images were not ticked comes at the end', () {
    expect('${report(whatsapp: 10)}', isNot(contains('not ticked')));
    final text =
        '${report(whatsapp: 10)..ticks = 'Why images were not ticked:'}';
    expect(text, endsWith('\nWhy images were not ticked:'));
  });

  test('where the space is, with videos only when they may be seen', () {
    expect('${report(whatsapp: 10)}', isNot(contains('Where the space is')));
    final some = report(whatsapp: 10)
      ..spaceTook = const Duration(milliseconds: 12)
      ..space = const {
        MediaSource.camera: PlaceSummary(count: 3, bytes: 0),
        MediaSource.whatsapp: PlaceSummary(count: 40, bytes: 5200000),
      };
    expect(
      '$some',
      contains(
        'Where the space is, known 12.0 ms after the list:\n'
        '  whatsapp: 40, 5.2 MB\n'
        '  camera: 3, size not known\n'
        '  videos from chats: not allowed to look\n',
      ),
    );
    some.chatVideos = const PlaceSummary(count: 2, bytes: 9000000);
    expect('$some', contains('  videos from chats: 2, 9.0 MB\n'));
  });

  test('images from Telegram are read among those from WhatsApp', () {
    final text =
        '${report(whatsapp: 600)..counts = {MediaSource.whatsapp: 600, MediaSource.telegram: 400, MediaSource.camera: 1000}}';
    expect(text, contains('1000 chat images read after 1 min 42 s'));
  });

  test('with fewer images it says what is calculated', () {
    final text = '${report(whatsapp: 1000)}';
    expect(text, contains('1000 chat images read after 1 min 42 s'));
    expect(text, contains('At that pace 3000 would take 5 min 2 s'));
  });

  test('memory along the way counts from the first image that was read', () {
    final slow = SpeedReport()
      ..steps.add((
        at: const Duration(seconds: 1),
        progress: at(ScanStage.listing, 4000),
      ))
      ..sawMemory(100000000)
      ..steps.add((
        at: const Duration(seconds: 9),
        progress: at(ScanStage.reading, 1000),
      ))
      ..sawMemory(200000000)
      ..steps.add((
        at: const Duration(seconds: 99),
        progress: at(ScanStage.reading, 2100),
      ))
      ..sawMemory(150000000);
    expect(slow.memoryByThousand, [200000000, 200000000]);
    expect('$slow', contains('each 1000 images: 200.0 MB, 200.0 MB'));
  });

  test('a run on a warm phone says so', () {
    expect('${report(whatsapp: 1000)}', isNot(contains('NOT AT FULL')));
    expect(
      '${report(whatsapp: 1000)..stepsSpared = 2}',
      contains('NOT AT FULL SPEED: at 2 of 5 steps'),
    );
  });

  test('memory as Google counts it, open and behind other apps', () {
    expect('${report(whatsapp: 10)}', isNot(contains('Google Play')));
    final some = report(whatsapp: 10)
      ..countedOpen.addAll([for (var i = 1; i <= 10; i++) i * 30000000]);
    expect(
      '$some',
      contains(
        'Memory as Google Play counts it, anonymous and swapped:\n'
        '  app open: most 300.0 MB, 9 of 10 looks up to 270.0 MB, '
        'no limit on this phone\n'
        '  behind other apps: not measured\n',
      ),
    );
    some
      ..allowed = (open: 2000000000, behind: 1000000000)
      ..countedBehind.add(150000000);
    expect(
      '$some',
      contains(
        '  behind other apps: most 150.0 MB, 9 of 10 looks up to 150.0 MB, '
        'limit 1000.0 MB\n',
      ),
    );
  });

  test('memory, late frames and leaving the app', () {
    final text =
        '${report(whatsapp: 1000)
          ..sawMemory(200000000)
          ..sawMemory(150000000)
          ..memorySplit = <String, int>{'native': 120000000, 'Java': 30000000}
          ..sawFrame(const Duration(milliseconds: 9), _budget)
          ..sawFrame(const Duration(milliseconds: 40), _budget)
          ..timesLeft = 1}';
    expect(text, contains('Most memory: 200.0 MB'));
    expect(text, contains('Of it: native 120.0 MB, Java 30.0 MB'));
    expect(text, contains('2 frames, 1 late, slowest 40 ms'));
    expect(text, contains('NOT VALID'));
  });
}

const Duration _budget = Duration(milliseconds: 16);
