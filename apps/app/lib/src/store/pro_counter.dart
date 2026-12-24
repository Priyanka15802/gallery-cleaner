import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/billing_client_wrappers.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';
import 'package:in_app_purchase_storekit/in_app_purchase_storekit.dart';
import 'package:in_app_purchase_storekit/store_kit_2_wrappers.dart';

/// The one thing we sell, with the same name in both stores.
const String proProductId = 'pro_lifetime';

/// What the store says this person has.
enum Held { nothing, pending, pro }

/// The person closed the store's own sign-in box.
class RestoreCancelled implements Exception {}

/// The few things we ask of Google Play or the App Store. Any call may throw
/// an [Exception] when the store cannot be reached.
abstract interface class ProCounter {
  factory ProCounter.ofThisPhone() => switch (defaultTargetPlatform) {
    TargetPlatform.android => _PlayCounter(),
    TargetPlatform.iOS => _AppleCounter(),
    _ => throw UnsupportedError('There is no store on this device.'),
  };

  Stream<List<PurchaseDetails>> get updates;

  /// Null when the store does not know the product or cannot be reached.
  Future<ProductDetails?> find();

  Future<Held> held();

  /// Asks the store to look again for purchases made on another phone.
  Future<void> lookAgain();

  /// Opens the store's own payment sheet. The result arrives in [updates].
  /// False when the sheet did not open.
  Future<bool> open(ProductDetails product);

  /// Tells the store that the person has what they paid for. Google gives the
  /// money back after three days without this.
  Future<void> finish(PurchaseDetails purchase);
}

abstract class _Counter implements ProCounter {
  final InAppPurchase _shop = InAppPurchase.instance;

  @override
  Stream<List<PurchaseDetails>> get updates => _shop.purchaseStream;

  Future<bool> _isOpen() => _shop.isAvailable();

  @override
  Future<ProductDetails?> find() async {
    if (!await _isOpen()) return null;
    final answer = await _shop.queryProductDetails(<String>{proProductId});
    return answer.productDetails.where((p) => p.id == proProductId).firstOrNull;
  }

  @override
  Future<bool> open(ProductDetails product) => _shop.buyNonConsumable(
    purchaseParam: PurchaseParam(productDetails: product),
  );

  @override
  Future<void> finish(PurchaseDetails purchase) =>
      _shop.completePurchase(purchase);
}

class _PlayCounter extends _Counter {
  late final InAppPurchaseAndroidPlatformAddition _play = _shop
      .getPlatformAddition<InAppPurchaseAndroidPlatformAddition>();
  Future<void>? _reconnecting;

  /// The library connects once, at the start. If Google Play was not ready
  /// then, connect again. Setting the normal billing choice does that.
  @override
  Future<bool> _isOpen() async {
    if (await _shop.isAvailable()) return true;
    await (_reconnecting ??= _play
        .setBillingChoice(BillingChoiceMode.playBillingOnly)
        .whenComplete(() => _reconnecting = null));
    return _shop.isAvailable();
  }

  @override
  Future<Held> held() async {
    if (!await _isOpen()) throw Exception('Google Play cannot be reached.');
    // Not restorePurchases(): that one also calls unfinished payments restored.
    return heldOnPlay(await _play.queryPastPurchases(), finish);
  }

  /// Google Play is already up to date.
  @override
  Future<void> lookAgain() async {}
}

/// Reads Google Play's answer, and finishes a payment that was completed while
/// the app was closed.
Future<Held> heldOnPlay(
  QueryPurchaseDetailsResponse answer,
  Future<void> Function(PurchaseDetails) finish,
) async {
  if (answer.error case final error?) throw Exception(error.message);
  var held = Held.nothing;
  for (final purchase in answer.pastPurchases) {
    if (purchase.productID != proProductId) continue;
    if (purchase.status == PurchaseStatus.purchased) {
      if (purchase.pendingCompletePurchase) await finish(purchase);
      return Held.pro;
    }
    if (purchase.status == PurchaseStatus.pending) held = Held.pending;
  }
  return held;
}

class _AppleCounter extends _Counter {
  /// Refunded purchases are not in this list.
  @override
  Future<Held> held() async =>
      (await SK2Transaction.currentEntitlements()).any(
        (t) => t.productId == proProductId,
      )
      ? Held.pro
      : Held.nothing;

  @override
  Future<void> lookAgain() async {
    try {
      await _shop
          .getPlatformAddition<InAppPurchaseStoreKitPlatformAddition>()
          .sync();
    } on PlatformException catch (e) {
      if ('${e.details}'.contains('userCancelled')) throw RestoreCancelled();
      rethrow;
    }
  }
}
