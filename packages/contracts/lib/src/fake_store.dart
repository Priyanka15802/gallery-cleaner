import 'dart:async';

import 'store_api.dart';

/// A pretend store, so the Pro screen works before store accounts exist.
class FakeStore implements StoreApi {
  FakeStore({
    ProStatus start = ProStatus.free,
    this.nextOutcome = PurchaseOutcome.bought,
    this.priceText = '₹199.00',
  }) : _status = start;

  PurchaseOutcome nextOutcome;
  final String priceText;
  ProStatus _status;
  final StreamController<ProStatus> _changes =
      StreamController<ProStatus>.broadcast();

  @override
  Stream<ProStatus> status() async* {
    yield _status;
    yield* _changes.stream;
  }

  @override
  Future<ProOffer?> offer() async => ProOffer(priceText: priceText);

  @override
  Future<PurchaseOutcome> buy() async {
    if (_status == ProStatus.pro) return PurchaseOutcome.alreadyOwned;
    if (nextOutcome == PurchaseOutcome.bought) _set(ProStatus.pro);
    return nextOutcome;
  }

  @override
  Future<PurchaseOutcome> restore() async => _status == ProStatus.pro
      ? PurchaseOutcome.alreadyOwned
      : PurchaseOutcome.unavailable;

  void _set(ProStatus value) {
    _status = value;
    _changes.add(value);
  }
}
