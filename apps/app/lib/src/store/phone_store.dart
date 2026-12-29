import 'dart:async';
import 'dart:convert';

import 'package:contracts/contracts.dart';
import 'package:flutter/widgets.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import 'pro_counter.dart';

/// Pro through Google Play or the App Store.
///
/// The store on the phone is the only record of who has Pro. We keep no copy.
class PhoneStore implements StoreApi {
  PhoneStore(this._counter, {this.patience = const Duration(seconds: 8)}) {
    _updates = _counter.updates.listen((all) => all.forEach(_heard));
    _firstCheck = _check();
    // A UPI payment can finish in another app, and a refund can arrive.
    _lifecycle = AppLifecycleListener(onResume: _check);
  }

  final ProCounter _counter;

  /// How long to wait for an answer that needs nothing from the person.
  final Duration patience;

  final StreamController<ProStatus> _changes =
      StreamController<ProStatus>.broadcast();
  late final StreamSubscription<List<PurchaseDetails>> _updates;
  late final AppLifecycleListener _lifecycle;
  late final Future<void> _firstCheck;
  ProStatus _status = ProStatus.unknown;
  Completer<PurchaseOutcome>? _buying;

  /// The store's list can be a moment behind its own payment sheet. After a
  /// purchase, only a refund or the next start of the app takes Pro away.
  bool _boughtNow = false;

  /// Counts the questions to the store, so that an older answer that comes late
  /// does not replace a newer one.
  int _asked = 0;
  int _answered = 0;

  /// Starts with the store's first answer, or `unknown` if there is none.
  @override
  Stream<ProStatus> status() {
    StreamSubscription<ProStatus>? changes;
    late final StreamController<ProStatus> out;
    out = StreamController<ProStatus>(
      onListen: () async {
        await _firstCheck;
        if (!out.hasListener) return;
        out.add(_status);
        changes = _changes.stream.listen(out.add);
      },
      onCancel: () => changes?.cancel(),
    );
    return out.stream;
  }

  @override
  Future<ProOffer?> offer() async {
    final product = await _find();
    return product == null ? null : ProOffer(priceText: product.price);
  }

  @override
  Future<PurchaseOutcome> buy() {
    // If the store never answered an earlier try, this one replaces it.
    _settle(PurchaseOutcome.cancelled);
    final buying = _buying = Completer<PurchaseOutcome>();
    unawaited(_open(buying));
    return buying.future;
  }

  Future<void> _open(Completer<PurchaseOutcome> buying) async {
    void settle(PurchaseOutcome outcome) {
      if (identical(_buying, buying)) _settle(outcome);
    }

    // Nobody should pay twice while a first payment is on its way.
    switch (await _check()) {
      case Held.pro:
        return settle(PurchaseOutcome.alreadyOwned);
      case Held.pending:
        return settle(PurchaseOutcome.pending);
      case Held.nothing || null:
    }
    final product = await _find();
    if (product == null) return settle(PurchaseOutcome.unavailable);
    if (!identical(_buying, buying)) return;
    var opened = false;
    try {
      opened = await _counter.open(product);
    } on Exception catch (_) {}
    if (!opened) settle(await _whyNot());
  }

  @override
  Future<PurchaseOutcome> restore() async {
    var held = await _check();
    if (held == Held.nothing) {
      try {
        await _counter.lookAgain();
      } on RestoreCancelled {
        return PurchaseOutcome.cancelled;
      } on Exception catch (_) {
        return PurchaseOutcome.failed;
      }
      held = await _check();
    }
    return switch (held) {
      Held.pro => PurchaseOutcome.alreadyOwned,
      Held.pending => PurchaseOutcome.pending,
      Held.nothing => PurchaseOutcome.unavailable,
      null => PurchaseOutcome.failed,
    };
  }

  void dispose() {
    _lifecycle.dispose();
    unawaited(_updates.cancel());
    unawaited(_changes.close());
  }

  Future<ProductDetails?> _find() async {
    try {
      return await _counter.find().timeout(patience);
    } on Exception catch (_) {
      return null;
    }
  }

  /// Asks the store what this person has. Null when it does not answer in time,
  /// and then nothing changes yet. A late answer still counts when it comes:
  /// somebody may have paid while the app was closed.
  Future<Held?> _check() =>
      _ask(++_asked).timeout(patience, onTimeout: () => null);

  Future<Held?> _ask(int question) async {
    final Held held;
    try {
      held = await _counter.held();
    } on Exception catch (_) {
      return null;
    }
    if (_boughtNow) return Held.pro;
    if (question > _answered) {
      _answered = question;
      _set(held == Held.pro ? ProStatus.pro : ProStatus.free);
    }
    return held;
  }

  void _heard(PurchaseDetails purchase) {
    // Google Play sends "cancelled" and errors without a product.
    final isOurs = purchase.productID == proProductId;
    if (!isOurs && purchase.productID.isNotEmpty) return;
    switch (purchase.status) {
      case PurchaseStatus.pending:
        _settle(PurchaseOutcome.pending);
      case PurchaseStatus.canceled:
        _settle(PurchaseOutcome.cancelled);
      case PurchaseStatus.error:
        unawaited(_whyNot(purchase.error).then(_settle));
      case PurchaseStatus.purchased || PurchaseStatus.restored:
        if (isOurs && !_isRefund(purchase)) {
          _boughtNow = true;
          _set(ProStatus.pro);
          _settle(PurchaseOutcome.bought);
        } else {
          if (isOurs) _boughtNow = false;
          unawaited(_check());
        }
        if (isOurs && purchase.pendingCompletePurchase) {
          unawaited(_finish(purchase));
        }
    }
  }

  /// If this fails, the next check or the next start finishes it.
  Future<void> _finish(PurchaseDetails purchase) async {
    try {
      await _counter.finish(purchase);
    } on Exception catch (_) {}
  }

  /// "You already own this" also arrives as an error, so ask before saying
  /// that a payment failed.
  Future<PurchaseOutcome> _whyNot([IAPError? error]) async =>
      switch (await _check()) {
        Held.pro => PurchaseOutcome.alreadyOwned,
        Held.pending => PurchaseOutcome.pending,
        null => PurchaseOutcome.unavailable,
        Held.nothing =>
          _storeIsAway.hasMatch(error?.message ?? '')
              ? PurchaseOutcome.unavailable
              : PurchaseOutcome.failed,
      };

  void _set(ProStatus status) {
    if (_status == status || _changes.isClosed) return;
    _status = status;
    _changes.add(status);
  }

  void _settle(PurchaseOutcome outcome) {
    final buying = _buying;
    _buying = null;
    buying?.complete(outcome);
  }
}

/// Google Play's names for "no connection".
final RegExp _storeIsAway = RegExp(
  'billingUnavailable|serviceUnavailable|serviceDisconnected|networkError',
);

/// The App Store reports a refund as a purchase with a date of return.
bool _isRefund(PurchaseDetails purchase) {
  try {
    final details = jsonDecode(purchase.verificationData.localVerificationData);
    return details is Map && details['revocationDate'] != null;
  } on FormatException {
    return false;
  }
}
