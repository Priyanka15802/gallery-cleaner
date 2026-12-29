import 'models.dart';

final class PosterSummary {
  const PosterSummary({required this.count, required this.bytes});

  final int count;
  final int bytes;
}

/// Posters and announcements from chats whose day has passed: a class, a sale,
/// a meeting. They are on no shelf, and nothing here is ever ticked in advance.
/// The same object is also the `EngineApi`.
abstract interface class PosterApi {
  /// Complete once a search has finished.
  Future<PosterSummary> posterSummary();

  /// Oldest first. Whatever may be meant for this person alone, came within the
  /// last 30 days or names a day that is still to come is left out.
  /// `EngineApi.keep`, `moveToBin` and `thumbnail` work with these ids as with
  /// any other.
  Future<List<Finding>> posters({int offset = 0, int limit = 120});
}
