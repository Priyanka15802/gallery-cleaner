import 'package:app/src/pretend_gallery.dart';
import 'package:contracts/contracts.dart';

/// A phone on which there is nothing to find, or on which things go wrong.
class QuietPhone extends PretendGallery {
  QuietPhone({
    super.count = 0,
    super.startAccess = PhotoAccess.full,
    this.broken = false,
  }) : super(tick: Duration.zero);

  bool broken;

  @override
  Stream<ScanProgress> scan({bool fresh = false}) =>
      broken ? Stream<ScanProgress>.error(Exception()) : super.scan();

  @override
  Future<List<Finding>> findings(
    Shelf shelf, {
    int offset = 0,
    int limit = 120,
    String? festivalKey,
  }) => broken
      ? Future<List<Finding>>.error(Exception())
      : super.findings(shelf, offset: offset, limit: limit);

  @override
  Future<BinState> binState() =>
      broken ? Future<BinState>.error(Exception()) : super.binState();
}
