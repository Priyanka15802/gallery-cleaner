import 'package:contracts/contracts.dart';

/// How many images go in one move (B77). Everybody can clear every shelf, as
/// often as they like; only Pro takes everything in one go. These two numbers
/// stand nowhere else in the code. One may be raised later, never lowered:
/// that would break a promise.
abstract final class OneMove {
  /// Without Pro.
  static const int free = 11;

  /// Without Pro, in the very first clean.
  static const int first = 51;

  /// Null when there is no limit. Without an answer from the store the limit
  /// holds, and the way to Pro also leads to "Restore purchase".
  static int? limit(ProStatus status, {required bool isFirst}) =>
      status == ProStatus.pro
      ? null
      : isFirst
      ? first
      : free;
}
