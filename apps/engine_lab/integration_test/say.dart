import 'dart:io';
import 'dart:ui';

// ignore: avoid_print
void say(String text) => print('BIN_TEST $text');

/// What to press when the phone asks its next questions.
/// `tool/bin_on_emulator.sh` reads it from the app's own folder.
void answerWith({required bool yes}) =>
    File('${Directory.systemTemp.path}/answer')
        .writeAsStringSync(yes ? 'yes' : 'no');

Future<T> timed<T>(String name, Future<T> Function() work) async {
  final clock = Stopwatch()..start();
  final result = await work();
  say('$name took ${clock.elapsedMilliseconds} ms');
  return result;
}

/// Call this last. The script reads the phone's screen to answer its questions, and
/// Android takes that for a screen reader. A test that ends just then fails, although
/// nothing is wrong. Android notices a moment later that the reader has gone.
Future<void> untilNobodyReadsTheScreen() async {
  final clock = Stopwatch()..start();
  while (PlatformDispatcher.instance.semanticsEnabled &&
      clock.elapsed < const Duration(seconds: 30)) {
    await Future<void>.delayed(const Duration(milliseconds: 200));
  }
}
