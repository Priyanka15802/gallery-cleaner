import 'dart:io';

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
