import 'package:app/l10n/app_text.dart';
import 'package:app/src/app.dart';
import 'package:app/src/brand.g.dart';
import 'package:app/src/pretend_gallery.dart';
import 'package:app/src/routes.dart';
import 'package:app/src/state/mail_app.dart';
import 'package:contracts/contracts.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  late AppText text;

  /// The links the app asked the phone to open, and what it copied.
  late List<String> opened;
  late List<String> copied;

  Future<void> show(
    WidgetTester tester,
    String route, {
    bool hasMailApp = true,
  }) async {
    opened = <String>[];
    copied = <String>[];
    final messenger = tester.binding.defaultBinaryMessenger
      ..setMockMethodCallHandler(MailApp.phone, (call) async {
        if (call.method == 'model') return 'Pretend M1 & Co';
        expect(call.method, 'open');
        opened.add(call.arguments as String);
        return hasMailApp;
      })
      ..setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') {
          copied.add((call.arguments as Map)['text'] as String);
        }
        return null;
      });
    addTearDown(() {
      messenger
        ..setMockMethodCallHandler(MailApp.phone, null)
        ..setMockMethodCallHandler(SystemChannels.platform, null);
    });
    tester.view
      ..physicalSize = const Size(360, 740)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    text = await AppText.delegate.load(const Locale('en'));
    await tester.pumpWidget(
      GalleryApp(
        engine: PretendGallery(count: 20, tick: Duration.zero),
        store: FakeStore(),
        locale: const Locale('en'),
      ),
    );
    await tester.pumpAndSettle();
    tester.state<NavigatorState>(find.byType(Navigator)).pushNamed(route);
    await tester.pumpAndSettle();
  }

  Future<void> write(WidgetTester tester) async {
    final line = find.text(text.settingsWrite);
    await tester.scrollUntilVisible(
      line,
      150,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.ensureVisible(line);
    await tester.pumpAndSettle();
    await tester.tap(line);
    await tester.pumpAndSettle();
  }

  testWidgets('Write to us opens a mail with the version and the model', (
    tester,
  ) async {
    await show(tester, Routes.settings);
    await write(tester);
    final mail = Uri.parse(opened.single);
    expect(mail.scheme, 'mailto');
    expect(mail.path, Brand.supportEmail);
    expect(mail.queryParameters['subject'], Brand.name);
    expect(mail.queryParameters['body']!.trim().split('\r\n'), <String>[
      '${Brand.name} ${Brand.version}',
      'Pretend M1 & Co',
    ]);
    expect(opened.single, isNot(contains('+')));
    expect(copied, isEmpty);
    expect(find.text(text.settingsWriteCopied), findsNothing);
  });

  testWidgets('without a mail app the line copies the address', (tester) async {
    await show(tester, Routes.settings, hasMailApp: false);
    await write(tester);
    expect(opened, hasLength(1));
    expect(copied, <String>[Brand.supportEmail]);
    expect(find.text(text.settingsWriteCopied), findsOneWidget);
  });

  testWidgets('the policy names the owner and shows the address', (
    tester,
  ) async {
    await show(tester, Routes.privacy);
    final contact = find.text(Brand.supportEmail);
    // The policy has grown past 50 steps of 300 (C51).
    await tester.scrollUntilVisible(
      contact,
      500,
      scrollable: find.byType(Scrollable).last,
    );
    expect(contact, findsOneWidget);
    expect(
      find.text(
        'Nitin Vijay Pandit makes this app in India. For a question or a '
        'complaint about privacy, write to:',
      ),
      findsOneWidget,
    );
  });
}
