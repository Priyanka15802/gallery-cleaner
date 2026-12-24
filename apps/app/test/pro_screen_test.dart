import 'package:app/l10n/app_text.dart';
import 'package:app/src/app.dart';
import 'package:app/src/pretend_gallery.dart';
import 'package:contracts/contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// A pretend store that can lose its connection.
class PatchyStore extends FakeStore {
  bool offline = true;

  @override
  Future<ProOffer?> offer() async => offline ? null : super.offer();

  @override
  Future<PurchaseOutcome> restore() async =>
      offline ? PurchaseOutcome.failed : super.restore();
}

Future<AppText> openPro(
  WidgetTester tester,
  StoreApi store, {
  Locale locale = const Locale('en'),
}) async {
  await tester.pumpWidget(
    GalleryApp(
      engine: PretendGallery(count: 10, tick: Duration.zero),
      store: store,
      locale: locale,
    ),
  );
  await tester.pumpAndSettle();
  tester.state<NavigatorState>(find.byType(Navigator)).pushNamed('/pro');
  await tester.pumpAndSettle();
  return AppText.delegate.load(locale);
}

Future<void> tap(WidgetTester tester, String label) async {
  await tester.ensureVisible(find.text(label));
  await tester.pumpAndSettle();
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
}

void main() {
  for (final locale in const <Locale>[
    Locale('en'),
    Locale('hi'),
    Locale('mr'),
  ]) {
    testWidgets('buy, at twice the text size, in $locale', (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      final text = await openPro(tester, FakeStore(), locale: locale);
      await tap(tester, text.proBuy('₹199.00'));
      expect(find.text(text.proOwned), findsOneWidget);
      expect(find.text(text.proRestore), findsNothing);
    });
  }

  testWidgets('cancel says nothing and leaves the button', (tester) async {
    final store = FakeStore(nextOutcome: PurchaseOutcome.cancelled);
    final text = await openPro(tester, store);
    await tap(tester, text.proBuy('₹199.00'));
    expect(find.text(text.proFailed), findsNothing);
    expect(find.text(text.proBuy('₹199.00')), findsOneWidget);
  });

  testWidgets('an unfinished payment says so and stays', (tester) async {
    final store = FakeStore(nextOutcome: PurchaseOutcome.pending);
    final text = await openPro(tester, store);
    await tap(tester, text.proBuy('₹199.00'));
    await tester.pump(const Duration(minutes: 1));
    expect(find.text(text.proPending), findsOneWidget);
    expect(find.text(text.proOwned), findsNothing);
  });

  testWidgets('restore finds nothing', (tester) async {
    final text = await openPro(tester, FakeStore());
    await tap(tester, text.proRestore);
    expect(find.text(text.proNotFound), findsOneWidget);
  });

  testWidgets('a person with Pro sees no price', (tester) async {
    final text = await openPro(tester, FakeStore(start: ProStatus.pro));
    expect(find.text(text.proOwned), findsOneWidget);
    expect(find.text(text.proBuy('₹199.00')), findsNothing);
  });

  testWidgets('no store, then trying again', (tester) async {
    final store = PatchyStore();
    final text = await openPro(tester, store);
    expect(find.text(text.proUnavailable), findsOneWidget);
    await tap(tester, text.proRestore);
    expect(find.text(text.proNotFound), findsNothing);
    expect(find.text(text.proUnavailable), findsOneWidget);
    store.offline = false;
    await tap(tester, text.proTryAgain);
    expect(find.text(text.proBuy('₹199.00')), findsOneWidget);
    expect(find.text(text.proUnavailable), findsNothing);
  });
}
