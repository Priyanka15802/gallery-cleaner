import 'models.dart';

final class NewsSummary {
  const NewsSummary({required this.count, required this.bytes});

  final int count;
  final int bytes;
}

/// News, tips and messages from chats that came more than 30 days ago:
/// cuttings from newspapers, tips for health and home, "share this with
/// everyone", and jokes with much writing (C51). They are on no shelf, and
/// nothing here is ever ticked in advance. An image is never both here and
/// among the posters. The same object is also the `EngineApi`.
abstract interface class NewsApi {
  /// Complete once a search has finished.
  Future<NewsSummary> newsSummary();

  /// Oldest first. Whatever may be meant for this person alone, names them or
  /// their family, is about faith or came within the last 30 days is left out.
  /// `EngineApi.keep`, `moveToBin` and `thumbnail` work with these ids as with
  /// any other.
  Future<List<Finding>> news({int offset = 0, int limit = 120});
}
