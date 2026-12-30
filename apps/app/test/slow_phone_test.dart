import 'dart:async';

import 'package:app/l10n/app_text.dart';
import 'package:app/src/app.dart';
import 'package:app/src/pretend_gallery.dart';
import 'package:app/src/state/phone_notes.dart';
import 'package:app/src/state/phone_tired.dart';
import 'package:app/src/widgets/passing_pictures.dart';
import 'package:contracts/contracts.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';


/// B72: on a phone as slow as the owner's, something is to be seen from the
/// first second on: the lens turns, a number grows, and their own pictures pass
/// by. Also when everything stands still.
void main() {
  late AppText text;
  late _SlowPhone phone;

  Future<void> search(
    WidgetTester tester, {
    required bool tired,
    Duration preview = Duration.zero,
    bool cleanedBefore = false,
  }) async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      PhoneTired.phone,
      (call) async => tired,
    );
    tester.view
      ..physicalSize = const Size(360, 740)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    text = await AppText.delegate.load(const Locale('en'));
    final notes = MemoryNotes();
    if (cleanedBefore) await notes.write('first_clean_done', 'yes');
    await tester.pumpWidget(
      GalleryApp(
        engine: phone = _SlowPhone(preview),
        store: FakeStore(),
        notes: notes,
        locale: const Locale('en'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(KitButton, text.welcomeButton));
  }

  int pictures() => find
      .descendant(
        of: find.byType(PassingPictures),
        matching: find.byType(Image),
      )
      .evaluate()
      .length;

  KitLens? lens() =>
      find.byType(KitLens).evaluate().firstOrNull?.widget as KitLens?;

  /// The number on the screen. Null while there is none.
  int? number(WidgetTester tester) {
    for (final e in find.textContaining('images so far').evaluate()) {
      final words = (e.widget as Text).data!;
      final n = int.parse(words.split(' ').first.replaceAll(',', ''));
      if (n != 88888) return n;
    }
    return null;
  }

  /// When each was there first.
  Future<({int? turns, int? counts, int? shows, int numbers, int most})> watch(
    WidgetTester tester,
    int milliseconds,
  ) async {
    int? turns;
    int? counts;
    int? shows;
    final numbers = <int>{};
    var most = 0;
    for (var at = 0; at <= milliseconds; at += 50) {
      if ((lens()?.speed ?? 0) > 0) turns ??= at;
      if (number(tester) case final n?) {
        counts ??= at;
        numbers.add(n);
      }
      if (pictures() > 0) shows ??= at;
      if (pictures() > most) most = pictures();
      await tester.pump(const Duration(milliseconds: 50));
    }
    return (
      turns: turns,
      counts: counts,
      shows: shows,
      numbers: numbers.length,
      most: most,
    );
  }

  const both = TargetPlatformVariant(<TargetPlatform>{
    TargetPlatform.android,
    TargetPlatform.iOS,
  });

  for (final cleaned in <bool>[false, true]) {
    final who = cleaned ? 'after an earlier clean' : 'on the first visit';

    testWidgets('the lens turns, a number grows and pictures pass, $who', (
      tester,
    ) async {
      await search(tester, tired: false, cleanedBefore: cleaned);
      final seen = await watch(tester, 3000);
      expect(seen.turns, lessThanOrEqualTo(1000));
      expect(seen.counts, lessThanOrEqualTo(1000));
      expect(seen.numbers, greaterThan(2));
      expect(seen.shows, lessThanOrEqualTo(2000));
      expect(seen.most, lessThanOrEqualTo(PassingPictures.most));
      // They still pass long after that.
      var late = 0;
      for (var i = 0; i < 100; i++) {
        await tester.pump(const Duration(milliseconds: 100));
        if (pictures() > 0) late++;
      }
      expect(late, greaterThan(50));
      await phone.end(tester);
    }, variant: both);

    testWidgets('three pictures and the number stand there on a phone where '
        'nothing moves, $who', (tester) async {
      await search(tester, tired: true, cleanedBefore: cleaned);
      final seen = await watch(tester, 2000);
      expect(seen.counts, lessThanOrEqualTo(1000));
      expect(seen.numbers, greaterThan(1));
      expect(seen.shows, lessThanOrEqualTo(2000));
      expect(pictures(), PassingPictures.most);
      await phone.end(tester);
    }, variant: both);
  }

  testWidgets('a phone that needs two seconds for a small preview shows them '
      'right then', (tester) async {
    await search(tester, tired: false, preview: const Duration(seconds: 2));
    final seen = await watch(tester, 3500);
    expect(seen.turns, lessThanOrEqualTo(1000));
    expect(seen.counts, lessThanOrEqualTo(1000));
    expect(seen.shows, lessThanOrEqualTo(3000));
    await phone.end(tester);
  }, variant: both);

  testWidgets('previews that never come do not end it', (tester) async {
    await search(tester, tired: false);
    phone.silentFor = 3;
    await tester.pump(const Duration(seconds: 1));
    expect(pictures(), 0);
    final seen = await watch(tester, 7000);
    expect(seen.shows, isNotNull);
    await phone.end(tester);
  });

  testWidgets('the first ones pass on once the phone says that it is well', (
    tester,
  ) async {
    await search(tester, tired: true);
    await watch(tester, 1500);
    expect(pictures(), PassingPictures.most);
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      PhoneTired.phone,
      (call) async => false,
    );
    // It is asked once a minute.
    await tester.pump(const Duration(minutes: 1));
    final before = phone.asked;
    await watch(tester, 2000);
    expect(phone.asked, greaterThan(before + 2));
    await phone.end(tester);
  });
}

/// Lists its images over 30 seconds, says which ones it looks at as the real
/// engine does, and has nothing on a shelf before [end].
class _SlowPhone extends PretendGallery {
  _SlowPhone(this.preview)
    : super(count: 300, startAccess: PhotoAccess.full, tick: Duration.zero);

  /// How long it needs for a small preview.
  final Duration preview;

  /// So many previews never come.
  int silentFor = 0;
  int asked = 0;

  final StreamController<String> _looking = StreamController.broadcast();
  final Completer<void> _over = Completer<void>();
  Timer? _timer;

  @override
  Stream<String> get lookingAt => _looking.stream;

  @override
  Future<Uint8List?> thumbnail(String id, {int size = 256}) async {
    asked++;
    if (silentFor > 0) {
      silentFor--;
      return Completer<Uint8List?>().future;
    }
    if (preview > Duration.zero) await Future<void>.delayed(preview);
    return super.thumbnail('fake-${id.split('-').last}', size: size);
  }

  @override
  Future<List<ShelfSummary>> shelves() async => const <ShelfSummary>[];

  static ScanProgress _at(ScanStage stage, int total) => ScanProgress(
    stage: stage,
    done: 0,
    total: total,
    foundCount: 0,
    foundBytes: 0,
  );

  @override
  Stream<ScanProgress> scan({bool fresh = false}) async* {
    var id = 0;
    yield _at(ScanStage.listing, 0);
    await Future<void>.delayed(const Duration(milliseconds: 500));
    _timer = Timer.periodic(
      const Duration(milliseconds: 200),
      (_) => _looking.add('chat-${id++ % 290}'),
    );
    for (var page = 1; page <= 60 && !_over.isCompleted; page++) {
      yield _at(ScanStage.listing, page * 50);
      await Future.any(<Future<void>>[
        _over.future,
        Future<void>.delayed(const Duration(milliseconds: 500)),
      ]);
    }
    await _over.future;
    yield _at(ScanStage.done, 3000);
  }

  Future<void> end(WidgetTester tester) async {
    _timer?.cancel();
    _over.complete();
    // Whatever still waits, a preview or the clock of the first card.
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(minutes: 1));
  }
}
