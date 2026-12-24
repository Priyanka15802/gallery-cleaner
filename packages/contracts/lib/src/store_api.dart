enum ProStatus { unknown, free, pro }

enum PurchaseOutcome {
  bought,
  alreadyOwned,
  cancelled,

  /// Some UPI and cash payments finish later.
  pending,
  unavailable,
  failed,
}

final class ProOffer {
  const ProOffer({required this.priceText});

  /// The store's own text, such as `₹199.00`. Never build a price yourself.
  final String priceText;
}

/// One payment, no subscription. The app store confirms it on the phone.
abstract interface class StoreApi {
  Stream<ProStatus> status();

  /// Null when the store cannot be reached.
  Future<ProOffer?> offer();

  Future<PurchaseOutcome> buy();

  Future<PurchaseOutcome> restore();
}
