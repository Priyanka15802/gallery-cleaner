import 'dart:async';
import 'dart:math';

/// The phone did not answer in time, or not before the search was stopped.
final class NoAnswer implements Exception {
  const NoAnswer();
}

/// Waits for the phone's answer about one image, but not for good. An image for
/// which the phone never answers would keep a search from its end, and Stop
/// from working.
///
/// The phone's side has shorter limits of its own. These catch what it misses.
final class Patience {
  Patience({this.step = const Duration(seconds: 1)});

  /// Time is counted in these, and not with one long clock: a phone freezes an
  /// app that is behind others. A long clock would run out at the moment the
  /// person comes back, although nothing was stuck.
  final Duration step;

  /// To open an image, or to read its words.
  static const int toOpen = 60;

  /// The careful look is far slower, and may have to wait for another one.
  static const int toLookCloser = 120;

  static const int _afterStop = 5;

  /// To read a whole file. Videos can have several gigabytes.
  static int toCompare(int bytes) => toOpen + max(0, bytes) ~/ 1000000;

  bool _stopped = false;

  /// From now on nothing is waited for longer than about five seconds.
  void stop() => _stopped = true;

  /// The answer to [question]. Ends with [NoAnswer] after so many [steps]. What
  /// the phone says later is not heard.
  Future<T> wait<T>(Future<T> question, int steps) {
    final answer = Completer<T>();
    Timer? clock;
    var left = steps;
    void count() {
      if (_stopped) left = min(left, _afterStop);
      if (left-- > 0) {
        clock = Timer(step, count);
      } else {
        answer.completeError(const NoAnswer(), StackTrace.current);
      }
    }

    count();
    question.then(
      (value) {
        clock?.cancel();
        if (!answer.isCompleted) answer.complete(value);
      },
      onError: (Object error, StackTrace stack) {
        clock?.cancel();
        if (!answer.isCompleted) answer.completeError(error, stack);
      },
    );
    return answer.future;
  }
}
