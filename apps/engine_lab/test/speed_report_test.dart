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
      contains('3000 WhatsApp images read after 5 min 2 s (target 5 min)'),
    );
    expect(text, contains('First ticked image: 1 min 42 s'));
    expect(text, contains('Ended: done, 5000 of 5000 after 6 min 42 s'));
    expect(text, contains('First shelf: none'));
    expect(text, isNot(contains('NOT VALID')));
  });

  test('with fewer images it says what is calculated', () {
    final text = '${report(whatsapp: 1000)}';
    expect(text, contains('1000 WhatsApp images read after 1 min 42 s'));
    expect(text, contains('At that pace 3000 would take 5 min 2 s'));
  });

  test('memory, late frames and leaving the app', () {
    final text =
        '${report(whatsapp: 1000)
          ..sawMemory(200000000)
          ..sawMemory(150000000)
          ..sawFrame(const Duration(milliseconds: 9), _budget)
          ..sawFrame(const Duration(milliseconds: 40), _budget)
          ..timesLeft = 1}';
    expect(text, contains('Most memory: 200.0 MB'));
    expect(text, contains('2 frames, 1 late, slowest 40 ms'));
    expect(text, contains('NOT VALID'));
  });
}

const Duration _budget = Duration(milliseconds: 16);
