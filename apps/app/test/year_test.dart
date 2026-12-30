import 'dart:io';

import 'package:app/l10n/app_text.dart';
import 'package:app/src/app.dart';
import 'package:app/src/screens/year_screen.dart';
import 'package:app/src/state/year_back.dart';
import 'package:app/src/widgets/more_list.dart';
import 'package:app/src/widgets/year_cards.dart';
import 'package:app/src/words.dart';
import 'package:contracts/contracts.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

import 'support/quiet_phone.dart';
import 'support/year_phone.dart';

YearInForwards _with(
  Map<Shelf, int> counts, {
  int year = 2026,
  DateTime? busiestDay,
  int busiestDayCount = 0,
  String? topFestivalKey,
  int topFestivalCount = 0,
  int? withDay,
}) => YearInForwards(
  year: year,
  counts: counts,
  byMonth: <int>[
    withDay ?? counts.values.fold(0, (sum, n) => sum + n),
    for (var i = 1; i < 12; i++) 0,
  ],
  busiestDay: busiestDay,
  busiestDayCount: busiestDayCount,
  topFestivalKey: topFestivalKey,
  topFestivalCount: topFestivalCount,
);

/// An engine that cannot count years, as before A36.
class _NoYears implements EngineApi {
  @override
  Object? noSuchMethod(Invocation invocation) =>
      throw UnsupportedError('${invocation.memberName}');
}

class _BrokenYears extends YearPhone {
  @override
  Future<YearInForwards?> year(int year) => Future.error(Exception());
}

void main() {
  late AppText text;
  // In every language the year is in it, and in no other row.
  final line = find.byWidgetPredicate(
    (w) => w is MoreRow && w.title.contains(RegExp('20[0-9]{2}')),
  );

  Finder button(String label) => find.widgetWithText(KitButton, label);

  Future<void> open(
    WidgetTester tester,
    EngineApi engine, {
    DateTime? day,
    String language = 'en',
  }) async {
    text = await AppText.delegate.load(Locale(language));
    await tester.pumpWidget(
      GalleryApp(
        key: UniqueKey(),
        engine: engine,
        store: FakeStore(),
        locale: Locale(language),
        now: () => day ?? DateTime(2026, 12, 28),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(button(text.welcomeButton));
    await tester.pumpAndSettle();
  }

  Future<void> openYear(WidgetTester tester) async {
    await tester.ensureVisible(line);
    await tester.pumpAndSettle();
    await tester.tap(line);
    await tester.pumpAndSettle();
    expect(find.byType(YearScreen), findsOneWidget);
  }

  test('the last year in January, and "so far" from February on', () async {
    for (final (day, year, soFar) in <(DateTime, int, bool)>[
      (DateTime(2026, 12), 2026, false),
      (DateTime(2026, 12, 31, 23, 59), 2026, false),
      (DateTime(2027), 2026, false),
      (DateTime(2027, 1, 31, 23, 59), 2026, false),
      (DateTime(2027, 2), 2027, true),
      (DateTime(2027, 11, 30), 2027, true),
      (DateTime(2027, 12), 2027, false),
    ]) {
      final phone = YearPhone(_with({Shelf.quotes: 50}, year: year));
      final back = await readYearBack(phone, day);
      expect(back?.soFar, soFar, reason: '$day');
      expect(phone.asked, <int>[year], reason: '$day');
    }
  });

  test('nothing below 50, and nothing from an engine without years', () async {
    final day = DateTime(2026, 12, 28);
    Future<YearBack?> read(Map<Shelf, int> counts) =>
        readYearBack(YearPhone(_with(counts)), day);
    expect(await read({Shelf.goodMorning: 40, Shelf.quotes: 9}), isNull);
    expect(await read({Shelf.goodMorning: 40, Shelf.quotes: 10}), isNotNull);
    expect(await readYearBack(_NoYears(), day), isNull);
    // A search has not finished yet.
    expect(
      await readYearBack(FakeEngine(startAccess: PhotoAccess.full), day),
      isNull,
    );
  });

  test('begins with good mornings, unless another kind came more often', () {
    bool first(Map<Shelf, int> counts) => YearBack(_with(counts)).morningsFirst;
    expect(first({Shelf.goodMorning: 60, Shelf.festivals: 60}), isTrue);
    expect(first({Shelf.goodMorning: 59, Shelf.festivals: 60}), isFalse);
    expect(first({Shelf.festivals: 60}), isFalse);
  });

  testWidgets('the sentence has its number in every language', (tester) async {
    for (final locale in AppText.supportedLocales) {
      final text = await AppText.delegate.load(locale);
      for (final numbers in <YearInForwards>[
        YearPhone.full,
        YearPhone.festive,
      ]) {
        for (final mine in <bool>[false, true]) {
          final (before, number, after) = text.yearSentence(
            YearBack(numbers),
            mine: mine,
          );
          expect(before, contains('${numbers.year}'), reason: '$locale');
          expect(
            number,
            numbers == YearPhone.full ? '1,240' : '12,489',
            reason: '$locale',
          );
          expect(after, isNotEmpty, reason: '$locale');
        }
      }
      expect(text.festivalOfYear('diwali-2026'), isNot(contains('2026')));
      expect(text.festivalOfYear('no-such-day-2026'), isNull);
      expect(text.festivalOfYear(null), isNull);
    }
  });

  testWidgets('one line under the shelves opens the page', (tester) async {
    await open(tester, YearPhone());
    expect(find.text('Your 2026 in forwards'), findsOneWidget);
    // Below the shelves with what came in chats, above the person's own.
    expect(
      tester.getTopLeft(line).dy,
      greaterThan(tester.getBottomLeft(find.byType(ShelfTile).first).dy),
    );
    expect(
      tester.getBottomLeft(line).dy,
      lessThan(tester.getTopLeft(find.text('Your own photos')).dy),
    );
    await openYear(tester);
    for (final words in <String>[
      '2026 wished you good morning or good night',
      '1,240',
      'times',
      '486',
      'festival greetings',
      '73',
      '318',
      '8 November',
      'the busiest day, with 86 images',
      'Diwali',
      'the festival with the most, 142 images',
    ]) {
      expect(
        find.text(words, skipOffstage: false),
        findsOneWidget,
        reason: words,
      );
    }
  });

  testWidgets('no line when there is nothing to tell', (tester) async {
    for (final phone in <EngineApi>[
      YearPhone(_with({Shelf.goodMorning: 49})),
      YearPhone(YearPhone.full, PhotoAccess.selectedOnly),
      _BrokenYears(),
      QuietPhone(),
    ]) {
      await open(tester, phone);
      expect(line, findsNothing, reason: '${phone.runtimeType}');
    }
  });

  testWidgets('no line while the search runs', (tester) async {
    final phone = FakeEngine(
      count: 300,
      startAccess: PhotoAccess.full,
      tick: const Duration(seconds: 5),
    );
    await open(tester, phone);
    await tester.pump(const Duration(seconds: 20));
    expect(line, findsNothing);
    for (var i = 0; i < 90; i++) {
      await tester.pump(const Duration(seconds: 5));
    }
    await tester.pumpAndSettle();
    expect(line, findsOneWidget);
  });

  testWidgets('a day or a festival that is not known has no card', (
    tester,
  ) async {
    await open(
      tester,
      YearPhone(
        _with(
          {Shelf.goodMorning: 60},
          busiestDay: DateTime(2026, 3, 4),
          busiestDayCount: 2,
          topFestivalKey: 'something-new-2026',
          topFestivalCount: 9,
        ),
      ),
    );
    await openYear(tester);
    expect(find.text('60'), findsOneWidget);
    expect(find.textContaining('4 March', skipOffstage: false), findsNothing);
    expect(find.textContaining('festival', skipOffstage: false), findsNothing);
  });

  test('no busiest day and no festival when too few days are known', () async {
    final text = await AppText.delegate.load(const Locale('en'));
    int names(int withDay) => YearFact.names(
      text,
      YearBack(
        _with(
          {Shelf.goodMorning: 100},
          withDay: withDay,
          busiestDay: DateTime(2026, 11, 8),
          busiestDayCount: 9,
          topFestivalKey: 'diwali-2026',
          topFestivalCount: 9,
        ),
      ),
    ).length;
    expect(names(75), 2);
    expect(names(74), 0);
  });

  testWidgets('Share shows the picture first, then opens the share sheet', (
    tester,
  ) async {
    const channel = MethodChannel('dev.fluttercommunity.plus/share');
    (int, int)? size;
    String? path;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
      call,
    ) async {
      final arguments = call.arguments as Map<Object?, Object?>;
      path = (arguments['paths']! as List<Object?>).single! as String;
      final png = ByteData.sublistView(File(path!).readAsBytesSync());
      size = (png.getUint32(16), png.getUint32(20));
      return 'somewhere';
    });
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        null,
      ),
    );
    await open(tester, YearPhone());
    await openYear(tester);
    await tester.ensureVisible(button(text.shareNow));
    await tester.pumpAndSettle();
    await tester.tap(button(text.shareNow));
    await tester.pumpAndSettle();
    expect(find.text(text.yearShareWhat), findsOneWidget);
    expect(size, isNull);
    expect(
      find.bySemanticsLabel(
        RegExp(
          'My 2026 in forwards. 2026 wished me good morning or good night '
          '1,240 times.*tidymento.app',
        ),
      ),
      findsOneWidget,
    );

    final share = button(text.shareNow).last;
    await tester.ensureVisible(share);
    await tester.pumpAndSettle();
    await tester.tap(share);
    for (var i = 0; i < 200 && (i == 0 || size == null); i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();
    }
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pumpAndSettle();
    expect(size, (1080, 1350));
    // Nothing stays behind.
    expect(File(path!).existsSync(), isFalse);
  });
}
