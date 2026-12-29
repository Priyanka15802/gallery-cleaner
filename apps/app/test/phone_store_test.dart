import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:app/src/store/phone_store.dart';
import 'package:app/src/store/pro_counter.dart';
import 'package:contracts/contracts.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/billing_client_wrappers.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';

/// Stands in for Google Play or the App Store.
class PretendCounter implements ProCounter {
  final StreamController<List<PurchaseDetails>> news =
      StreamController<List<PurchaseDetails>>.broadcast(sync: true);
  Held has = Held.nothing;

  /// What [lookAgain] finds.
  Held? elsewhere;
  bool offline = false;
  bool opens = true;
  bool cancelsSignIn = false;
  Completer<void>? slowly;
  int opened = 0;
  final List<PurchaseDetails> finished = <PurchaseDetails>[];

  @override
  Stream<List<PurchaseDetails>> get updates => news.stream;

  @override
  Future<ProductDetails?> find() async => offline
      ? null
      : ProductDetails(
          id: proProductId,
          title: 'Pro',
          description: '',
          price: '₹199.00',
          rawPrice: 199,
          currencyCode: 'INR',
        );

  @override
  Future<Held> held() async {
    if (offline) throw Exception('offline');
    final answer = has;
    await slowly?.future;
    return answer;
  }

  @override
  Future<void> lookAgain() async {
    if (cancelsSignIn) throw RestoreCancelled();
    has = elsewhere ?? has;
  }

  @override
  Future<bool> open(ProductDetails product) async {
    opened++;
    return opens;
  }

  @override
  Future<void> finish(PurchaseDetails purchase) async => finished.add(purchase);

  void say(
    PurchaseStatus status, {
    String product = proProductId,
    String details = '{}',
    String? error,
  }) => news.add(<PurchaseDetails>[
    PurchaseDetails(
        productID: product,
        verificationData: PurchaseVerificationData(
          localVerificationData: details,
          serverVerificationData: '',
          source: '',
        ),
        transactionDate: null,
        status: status,
      )
      ..pendingCompletePurchase = status == PurchaseStatus.purchased
      ..error = error == null
          ? null
          : IAPError(source: '', code: '', message: error),
  ]);
}

Future<void> settle() => pumpEventQueue();

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  late PretendCounter counter;
  late PhoneStore store;

  PhoneStore open({Duration patience = const Duration(seconds: 8)}) {
    final opened = PhoneStore(counter, patience: patience);
    addTearDown(opened.dispose);
    return opened;
  }

  void comeBack() {
    binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  }

  Future<PurchaseOutcome> buyThen(void Function() storeAnswers) async {
    final outcome = store.buy();
    await settle();
    expect(counter.opened, 1);
    storeAnswers();
    return outcome;
  }

  setUp(() {
    counter = PretendCounter();
    store = open();
  });

  test('the price is the store\'s own text', () async {
    expect((await store.offer())!.priceText, '₹199.00');
    counter.offline = true;
    expect(await store.offer(), isNull);
  });

  test('buying opens Pro and tells the store', () async {
    final outcome = await buyThen(() => counter.say(PurchaseStatus.purchased));
    expect(outcome, PurchaseOutcome.bought);
    expect(await store.status().first, ProStatus.pro);
    expect(counter.finished, hasLength(1));
    expect(await store.buy(), PurchaseOutcome.alreadyOwned);
    expect(counter.opened, 1);
  });

  test('cancelling changes nothing', () async {
    final outcome = await buyThen(
      () => counter.say(PurchaseStatus.canceled, product: ''),
    );
    expect(outcome, PurchaseOutcome.cancelled);
    expect(await store.status().first, ProStatus.free);
  });

  test('a UPI payment that finishes later opens Pro then', () async {
    final seen = <ProStatus>[];
    final listening = store.status().listen(seen.add);
    addTearDown(listening.cancel);

    final outcome = await buyThen(() => counter.say(PurchaseStatus.pending));
    expect(outcome, PurchaseOutcome.pending);
    expect(seen, <ProStatus>[ProStatus.free]);
    expect(counter.finished, isEmpty);

    // Trying again does not ask for a second payment.
    counter.has = Held.pending;
    expect(await store.buy(), PurchaseOutcome.pending);
    expect(counter.opened, 1);

    counter.say(PurchaseStatus.purchased);
    await settle();
    expect(seen, <ProStatus>[ProStatus.free, ProStatus.pro]);
    expect(counter.finished, hasLength(1));
  });

  test('a payment that finished in another app is seen on return', () async {
    expect(await store.status().first, ProStatus.free);
    counter.has = Held.pro;
    comeBack();
    await settle();
    expect(await store.status().first, ProStatus.pro);
  });

  test('an older answer does not take a new purchase away', () async {
    await settle();
    counter.slowly = Completer<void>();
    comeBack();
    await settle();
    counter.say(PurchaseStatus.purchased);
    counter.slowly!.complete();
    await settle();
    expect(await store.status().first, ProStatus.pro);

    // Nor does a list that is still behind.
    comeBack();
    await settle();
    expect(await store.status().first, ProStatus.pro);
  });

  test('a refund closes Pro', () async {
    await buyThen(() => counter.say(PurchaseStatus.purchased));
    expect(await store.status().first, ProStatus.pro);
    counter.say(PurchaseStatus.purchased, details: '{"revocationDate": 1}');
    await settle();
    expect(await store.status().first, ProStatus.free);
  });

  test('a failed payment, a lost connection and "already owned"', () async {
    expect(
      await buyThen(() => counter.say(PurchaseStatus.error, product: '')),
      PurchaseOutcome.failed,
    );
    counter.opened = 0;
    expect(
      await buyThen(
        () => counter.say(
          PurchaseStatus.error,
          product: '',
          error: 'BillingResponse.networkError',
        ),
      ),
      PurchaseOutcome.unavailable,
    );
    counter.opened = 0;
    expect(
      await buyThen(() {
        counter.has = Held.pro;
        counter.say(
          PurchaseStatus.error,
          product: '',
          error: 'BillingResponse.itemAlreadyOwned',
        );
      }),
      PurchaseOutcome.alreadyOwned,
    );
    expect(await store.status().first, ProStatus.pro);
  });

  test('a payment sheet that does not open is a failure', () async {
    counter.opens = false;
    expect(await store.buy(), PurchaseOutcome.failed);
  });

  test('a new try replaces one the store never answered', () async {
    final first = store.buy();
    await settle();
    final second = store.buy();
    expect(await first, PurchaseOutcome.cancelled);
    await settle();
    counter.say(PurchaseStatus.purchased);
    expect(await second, PurchaseOutcome.bought);
  });

  test('restore', () async {
    expect(await store.restore(), PurchaseOutcome.unavailable);
    counter.cancelsSignIn = true;
    expect(await store.restore(), PurchaseOutcome.cancelled);
    counter.cancelsSignIn = false;
    counter.elsewhere = Held.pro;
    expect(await store.restore(), PurchaseOutcome.alreadyOwned);
    expect(await store.status().first, ProStatus.pro);
  });

  test('without the store, nothing is claimed and nothing is lost', () async {
    counter.offline = true;
    final away = open();
    expect(await away.status().first, ProStatus.unknown);
    expect(await away.buy(), PurchaseOutcome.unavailable);
    expect(await away.restore(), PurchaseOutcome.failed);

    counter
      ..offline = false
      ..has = Held.pro;
    comeBack();
    await settle();
    expect(await away.status().first, ProStatus.pro);
    counter.offline = true;
    comeBack();
    await settle();
    expect(await away.status().first, ProStatus.pro);
  });

  test('a store that never answers does not hold up the app', () async {
    counter.slowly = Completer<void>();
    final slow = open(patience: const Duration(milliseconds: 10));
    expect(await slow.status().first, ProStatus.unknown);
  });

  test('a store that answers late still opens Pro', () async {
    final late = counter.slowly = Completer<void>();
    counter.has = Held.pro;
    final slow = open(patience: const Duration(milliseconds: 10));
    final seen = <ProStatus>[];
    final listening = slow.status().listen(seen.add);
    addTearDown(listening.cancel);
    await Future<void>.delayed(const Duration(milliseconds: 30));
    expect(seen, <ProStatus>[ProStatus.unknown]);
    late.complete();
    await settle();
    expect(seen, <ProStatus>[ProStatus.unknown, ProStatus.pro]);
  });

  test('a late answer does not replace a newer one', () async {
    await settle();
    final late = counter.slowly = Completer<void>();
    comeBack();
    await settle();
    counter
      ..slowly = null
      ..has = Held.pro;
    comeBack();
    await settle();
    late.complete();
    await settle();
    expect(await store.status().first, ProStatus.pro);
  });

  group('Google Play', () {
    GooglePlayPurchaseDetails purchase(PurchaseStateWrapper state) =>
        GooglePlayPurchaseDetails.fromPurchase(
          PurchaseWrapper(
            orderId: 'order',
            packageName: 'app',
            purchaseTime: 0,
            purchaseToken: 'token',
            signature: '',
            products: const <String>[proProductId],
            isAutoRenewing: false,
            originalJson: '{}',
            isAcknowledged: false,
            purchaseState: state,
          ),
        ).single;

    Future<(Held, int)> read(List<GooglePlayPurchaseDetails> past) async {
      var finished = 0;
      final held = await heldOnPlay(
        QueryPurchaseDetailsResponse(pastPurchases: past),
        (_) async => finished++,
      );
      return (held, finished);
    }

    test('an unfinished payment is not Pro', () async {
      expect(await read(<GooglePlayPurchaseDetails>[]), (Held.nothing, 0));
      expect(
        await read(<GooglePlayPurchaseDetails>[
          purchase(PurchaseStateWrapper.pending),
        ]),
        (Held.pending, 0),
      );
    });

    test('a payment finished while the app was closed is confirmed', () async {
      expect(
        await read(<GooglePlayPurchaseDetails>[
          purchase(PurchaseStateWrapper.purchased),
        ]),
        (Held.pro, 1),
      );
    });

    test('an error is not read as "nothing bought"', () {
      expect(
        heldOnPlay(
          QueryPurchaseDetailsResponse(
            pastPurchases: const <GooglePlayPurchaseDetails>[],
            error: IAPError(source: '', code: '', message: ''),
          ),
          (_) async {},
        ),
        throwsException,
      );
    });
  });

  test('the pretend App Store sells the same product, once', () {
    final shop = jsonDecode(
      File('ios/Runner/Pro.storekit').readAsStringSync(),
    ) as Map<String, dynamic>;
    final product = (shop['products'] as List<dynamic>).single as Map;
    expect(product['productID'], proProductId);
    expect(product['type'], 'NonConsumable');
    expect(shop['subscriptionGroups'], isEmpty);
  });
}
