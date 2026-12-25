// Random use (Track C, C13): taps through the whole app on the pretend
// engine in a random order that a seed fixes, and after every step checks
// three promises, and two things more:
//
// 1. Nothing goes into or out of the bin unless the person has just pressed
//    the button for it, and the phone's own box said yes. A move needs the
//    Move button of the question "Move N images to the bin?", and N must be
//    exactly the ticks the person could see.
// 2. Nothing that the rules never tick in advance (kept safe, devotional,
//    "Take a look", the copy that stays, below the confidence to tick, or
//    brought back from the bin) is ticked unless the person touched it.
// 3. The count and size above the Move button are those of the ticks that the
//    person can see in the grid, and every tile shows its own tick.
//
// Also: the app throws nothing, and after a tap on an image the image is still
// under the finger. What the person touched is read from what lies under the
// finger at the moment of the touch, so a grid that moves cannot fool it.
//
// Problems that are known and written up are in [knownBugs]: they are
// reported, not failed, so that the test guards everything else.
//
// To repeat a failure, run the seed and step from its message:
//   flutter test test/random_use_test.dart \
//     --dart-define=RANDOM_SEED=4 --dart-define=RANDOM_STEPS=213
//
// What it found is in docs/input/random_use.md.

import 'dart:math';

import 'package:app/l10n/app_text.dart';
import 'package:app/src/app.dart';
import 'package:app/src/screens/review_screen.dart';
import 'package:app/src/screens/swipe_screen.dart';
import 'package:app/src/state/phone_notes.dart';
import 'package:app/src/state/review_controller.dart';
import 'package:app/src/widgets/large_view.dart';
import 'package:app/src/words.dart';
import 'package:contracts/contracts.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart' show kTouchSlop;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

import 'support/random_phone.dart';

/// One phone and one person.
class Setup {
  const Setup(
    this.seed, {
    this.count = 300,
    this.tick = Duration.zero,
    this.startAccess = PhotoAccess.notAsked,
    this.answer = PhotoAccess.full,
    this.pro = false,
    this.iPhone = false,
    this.flaky = false,
    this.locale = 'en',
  });

  /// Any other seed: a phone and a person chosen by the seed itself.
  factory Setup.from(int seed) {
    final pick = Random(seed);
    T one<T>(List<T> all) => all[pick.nextInt(all.length)];
    return Setup(
      seed,
      count: one(const <int>[60, 300, 300, 600, 1200]),
      tick: one(const <Duration>[Duration.zero, Duration(milliseconds: 30)]),
      startAccess: one(const <PhotoAccess>[
        PhotoAccess.notAsked,
        PhotoAccess.notAsked,
        PhotoAccess.full,
        PhotoAccess.selectedOnly,
      ]),
      answer: one(const <PhotoAccess>[
        PhotoAccess.full,
        PhotoAccess.full,
        PhotoAccess.selectedOnly,
        PhotoAccess.denied,
      ]),
      pro: pick.nextBool(),
      iPhone: pick.nextInt(4) == 0,
      flaky: pick.nextInt(4) == 0,
      locale: one(const <String>[
        'en',
        'en',
        'hi',
        'mr',
        'gu',
        'bn',
        'ta',
        'te',
      ]),
    );
  }

  final int seed;
  final int count;

  /// Above zero, the scan is still at work while the person looks around.
  final Duration tick;
  final PhotoAccess startAccess;
  final PhotoAccess answer;
  final bool pro;
  final bool iPhone;
  final bool flaky;
  final String locale;

  @override
  String toString() => <String>[
    'seed $seed',
    '$count images',
    if (tick > Duration.zero) 'scan ${tick.inMilliseconds} ms a step',
    'access ${startAccess.name}',
    if (startAccess == PhotoAccess.notAsked) 'answer ${answer.name}',
    if (pro) 'Pro' else 'free',
    if (iPhone) 'iPhone' else 'Android',
    if (flaky) 'flaky phone',
    locale,
  ].join(', ');
}

const List<Setup> setups = <Setup>[
  Setup(1),
  Setup(
    2,
    count: 600,
    tick: Duration(milliseconds: 30),
    answer: PhotoAccess.selectedOnly,
    pro: true,
  ),
  Setup(3, iPhone: true, startAccess: PhotoAccess.full, locale: 'hi'),
  Setup(4, count: 1800, flaky: true, pro: true, locale: 'mr'),
  Setup(5, pro: true, startAccess: PhotoAccess.full),
  Setup(6, count: 120, tick: Duration(milliseconds: 30), locale: 'ta'),
];

/// Steps for each seed: 3,600 in all, about 2 minutes 20 seconds on the
/// machine that wrote this test.
const int stepsEach = 600;

/// Set to run one seed, for example to repeat a failure.
const int onlySeed = int.fromEnvironment('RANDOM_SEED');
const int onlySteps = int.fromEnvironment('RANDOM_STEPS');

/// Lists every new kind of problem instead of stopping at the first. For
/// looking for bugs, never for CI.
const bool survey = bool.fromEnvironment('RANDOM_SURVEY');

/// A problem that is known, written up, and not yet fixed. It is reported
/// but does not fail the test, so that everything else stays guarded.
class KnownBug {
  const KnownBug(this.name, this.doc, this.pattern);

  final String name;

  /// Its entry in docs/input/random_use.md.
  final String doc;
  final String pattern;

  bool matches(String problem) => RegExp(pattern).hasMatch(problem);
}

const String _doc = 'docs/input/random_use.md';

const List<KnownBug> knownBugs = <KnownBug>[
  KnownBug(
    'the grid moves under the finger after a tick',
    '$_doc#1-the-grid-moves-under-the-finger',
    r'^jump: ',
  ),
  KnownBug(
    'text keeps its old size after the phone text size changes',
    '$_doc#2-text-keeps-its-old-size',
    r"'debugSize == size'",
  ),
  KnownBug(
    'one by one does not fit a phone on its side with large text',
    '$_doc#3-one-by-one-does-not-fit-sideways',
    r'^threw on SwipeScreen: A RenderFlex overflowed',
  ),
  KnownBug(
    'a message is off the screen on a phone on its side with large text',
    '$_doc#4-a-message-off-the-screen',
    r'Floating SnackBar presented off screen',
  ),
];

/// What one step does, and what pressing it allows.
class Act {
  Act(
    this.what,
    this.run, {
    this.gate,
    this.touches = const <Touch>[],
    this.after,
  });

  final String what;
  final Future<void> Function() run;
  final Gate? gate;
  final List<Touch> touches;

  /// Looks once more when the step is over.
  final List<String> Function()? after;

  /// Seen before the press, for example a question with the wrong count.
  final List<String> problems = <String>[];
}

/// The person put a finger on one image of one shelf.
typedef Touch = (ReviewController review, String id);

void main() {
  final chosen = switch (onlySeed) {
    0 => setups,
    final seed when setups.any((s) => s.seed == seed) => <Setup>[
      setups.firstWhere((s) => s.seed == seed),
    ],
    final seed => <Setup>[Setup.from(seed)],
  };
  for (final setup in chosen) {
    testWidgets('random use, $setup', (tester) async {
      await Walk(tester, setup).go(onlySteps > 0 ? onlySteps : stepsEach);
    }, timeout: const Timeout(Duration(minutes: 5)));
  }
}

class Walk {
  Walk(this.tester, this.setup) : random = Random(setup.seed);

  final WidgetTester tester;
  final Setup setup;
  final Random random;

  /// Made once the platform is set, because an iPhone's bin works otherwise.
  late final RandomPhone phone = RandomPhone(
    Random(setup.seed + 1000),
    count: setup.count,
    startAccess: setup.startAccess,
    answer: setup.answer,
    tick: setup.tick,
    flaky: setup.flaky,
  );
  late final FakeStore store = FakeStore(
    start: setup.pro ? ProStatus.pro : ProStatus.free,
  );
  final PhoneNotes notes = MemoryNotes();

  /// What the person touched, on each open shelf.
  final Expando<Set<String>> touched = Expando<Set<String>>();

  final List<String> log = <String>[];
  final Map<String, int> counts = <String, int>{};
  final Map<String, int> known = <String, int>{};
  int step = 0;
  final Set<String> surveyed = <String>{};
  int unsettled = 0;
  int checked = 0;

  static const Map<String, int> _weights = <String, int>{
    'button': 6,
    'tile': 5,
    'shelf': 4,
    'row': 1,
    'icon': 1,
    'link': 1,
  };

  static const List<PurchaseOutcome> _outcomes = <PurchaseOutcome>[
    PurchaseOutcome.bought,
    PurchaseOutcome.bought,
    PurchaseOutcome.cancelled,
    PurchaseOutcome.pending,
    PurchaseOutcome.failed,
  ];

  Future<void> go(int steps) async {
    tester.view
      ..physicalSize = const Size(360, 740)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    if (setup.iPhone) debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    try {
      await _start();
      for (step = 1; step <= steps; step++) {
        store.nextOutcome = _outcomes[random.nextInt(_outcomes.length)];
        final act = _choose();
        log.add('$step: ${act.what}');
        final words = act.what.split(' ');
        final kind = words.first.endsWith('tap')
            ? words.take(2).join(' ')
            : words.first;
        counts.update(kind, (n) => n + 1, ifAbsent: () => 1);
        for (final (review, id) in act.touches) {
          (touched[review] ??= <String>{}).add(id);
        }
        phone.gate = act.gate;
        // Each error on its own, so that a known one cannot hide another.
        final errors = <FlutterErrorDetails>[];
        final onError = FlutterError.onError;
        FlutterError.onError = errors.add;
        try {
          await act.run();
          await _settle();
        } finally {
          phone.gate = null;
          FlutterError.onError = onError;
        }
        final screen = _screen();
        final problems = <String>[
          ...act.problems,
          for (final error in errors)
            'threw on $screen: '
                '${error.exceptionAsString().split('\n').take(14).join('\n  ')}',
          if (tester.takeException() case final Object error?)
            'threw on $screen: '
                '${'$error'.split('\n').take(14).join('\n  ')}',
          ...phone.problems,
          ...?act.after?.call(),
          ...await _look(),
        ];
        phone.problems.clear();
        _judge(problems);
      }
      debugPrint(
        'Random use, $setup: $steps steps, $checked shelf checks, '
        'moves ${phone.moves}, bring backs ${phone.restores}, '
        'emptyings ${phone.empties}, '
        'phone said yes ${phone.phoneYes} and no ${phone.phoneNo} times, '
        '${phone.inBin.length} in the bin at the end, '
        '$unsettled steps did not settle. Actions: $counts'
        '${known.isEmpty ? '' : '. Known bugs seen: $known'}',
      );
    } finally {
      debugDefaultTargetPlatformOverride = null;
      // Lets the pretend scan and the app's timers end.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 10));
    }
  }

  void _judge(List<String> problems) {
    for (final problem in problems) {
      final bug = knownBugs.where((b) => b.matches(problem)).firstOrNull;
      if (bug != null) {
        if (!known.containsKey(bug.name)) {
          debugPrint(
            'Known bug "${bug.name}" (${bug.doc}) at seed ${setup.seed}, '
            'step $step: $problem',
          );
        }
        known.update(bug.name, (n) => n + 1, ifAbsent: () => 1);
        continue;
      }
      final last = log.skip(max(0, log.length - 20)).join('\n  ');
      if (survey) {
        final kind = problem.split(RegExp(r'[0-9]')).first;
        if (surveyed.add(kind)) {
          debugPrint(
            'SURVEY seed ${setup.seed} step $step, ${_view()}: $problem\n  '
            '$last',
          );
        }
        continue;
      }
      fail(
        'Random use broke a promise.\n'
        '$setup, step $step.\n'
        '${_view()}.\n'
        'Problem: $problem\n'
        'Repeat: flutter test test/random_use_test.dart '
        '--dart-define=RANDOM_SEED=${setup.seed} '
        '--dart-define=RANDOM_STEPS=$step\n'
        'Last ${min(20, log.length)} actions:\n  $last',
      );
    }
  }

  Future<void> _start() async {
    await tester.pumpWidget(
      GalleryApp(
        key: UniqueKey(),
        engine: phone,
        store: store,
        notes: notes,
        reminders: FakeReminders(),
        locale: Locale(setup.locale),
      ),
    );
    await _settle();
  }

  /// Waits until the screen is still, but not for ever: a spinner that never
  /// stops is worth a note, not a hang.
  Future<void> _settle() async {
    try {
      await tester.pumpAndSettle(
        const Duration(milliseconds: 100),
        EnginePhase.sendSemanticsUpdate,
        const Duration(seconds: 30),
      );
    } on FlutterError catch (error) {
      if (!error.message.contains('timed out')) rethrow;
      unsettled++;
    }
  }

  String _view() =>
      'screen ${tester.view.physicalSize.width.round()}x'
      '${tester.view.physicalSize.height.round()}, text '
      '${tester.platformDispatcher.textScaleFactor}x';

  /// The screen in front, by the name of its widget.
  String _screen() {
    var name = 'no screen';
    _walk(tester.binding.rootElement!, (e) {
      final type = e.widget.runtimeType.toString();
      if (type.endsWith('Screen') ||
          type == 'LargeView' ||
          type == 'KitSheet') {
        if (find
            .byElementPredicate((x) => identical(x, e))
            .evaluate()
            .isNotEmpty) {
          name = type;
        }
      }
    });
    return name;
  }

  AppText get _text => AppText.of(tester.element(find.byType(Navigator).first));

  NavigatorState get _navigator =>
      tester.state<NavigatorState>(find.byType(Navigator).first);

  // Choosing ------------------------------------------------------------------

  Act _choose() {
    final roll = random.nextDouble();
    if (roll < 0.02) return _change();
    if (roll < 0.09 && _navigator.canPop()) {
      return Act('back', () async => _navigator.maybePop());
    }
    final swipe = find.byType(SwipeScreen).evaluate();
    if (roll < 0.30 && swipe.isNotEmpty) {
      final screen = swipe.first.widget as SwipeScreen;
      final current = screen.session.current;
      if (current != null) return _swipe(screen, current);
    }
    if (roll >= 0.30 && roll < 0.38) {
      final scroll = _scrollable();
      if (scroll != null) return scroll;
    }
    final targets = _targets();
    if (roll >= 0.38 && roll < 0.43) {
      final holds = targets['tile']!
          .where((e) => (e.widget as ImageTile).onHold != null)
          .toList();
      if (holds.isNotEmpty) {
        final tile = holds[random.nextInt(holds.length)];
        final at = _centre(tile);
        return Act(
          'hold ${_idOf(tile) ?? 'tile'}',
          () async => tester.longPressAt(at),
        );
      }
    }
    if (roll >= 0.43 &&
        roll < 0.46 &&
        find.byType(KitSheet).evaluate().isNotEmpty) {
      return Act(
        'outside the sheet',
        () async => tester.tapAt(const Offset(8, 8)),
      );
    }
    final kinds = targets.keys.where((k) => targets[k]!.isNotEmpty).toList();
    if (kinds.isEmpty) {
      return _navigator.canPop()
          ? Act('back (nothing to tap)', () async => _navigator.maybePop())
          : Act('restart (nothing to tap)', _start);
    }
    // Buttons, images and shelves lead somewhere; icons and rows are mostly
    // settings and the way back.
    final weighted = <String>[
      for (final kind in kinds)
        for (var i = 0; i < (_weights[kind] ?? 1); i++) kind,
    ];
    final kind = weighted[random.nextInt(weighted.length)];
    final list = targets[kind]!;
    return _tap(kind, list[random.nextInt(list.length)]);
  }

  /// Something about the phone changes: text size, its side, a trip to
  /// another app, or the app starts again.
  Act _change() {
    switch (random.nextInt(4)) {
      case 0:
        final scale = const <double>[1, 1.3, 2][random.nextInt(3)];
        return Act('text size ${scale}x', () async {
          tester.platformDispatcher.textScaleFactorTestValue = scale;
        });
      case 1:
        final size = tester.view.physicalSize;
        return Act(
          'turn the phone',
          () async => tester.view.physicalSize = Size(size.height, size.width),
        );
      case 2:
        return Act('away and back', () async {
          for (final state in <AppLifecycleState>[
            AppLifecycleState.inactive,
            AppLifecycleState.hidden,
            AppLifecycleState.paused,
            AppLifecycleState.hidden,
            AppLifecycleState.inactive,
            AppLifecycleState.resumed,
          ]) {
            tester.binding.handleAppLifecycleStateChanged(state);
            await tester.pump();
          }
        });
      default:
        return Act('restart', _start);
    }
  }

  Act _swipe(SwipeScreen screen, Finding current) {
    final images = find.descendant(
      of: find.byWidget(screen),
      matching: find.byType(GestureDetector),
    );
    final area = images.evaluate().firstWhere(
      (e) => (e.widget as GestureDetector).onHorizontalDragEnd != null,
    );
    final at = _centre(area);
    final dx = (random.nextDouble() * 2 - 1) * 320;
    final flick = random.nextInt(3) == 0;
    return Act(
      '${flick ? 'flick' : 'swipe'} ${dx.round()} on ${current.item.id}',
      () async => flick
          ? tester.flingFrom(at, Offset(dx, 0), 1500)
          : tester.dragFrom(at, Offset(dx, 0)),
      touches: <Touch>[(screen.review, current.item.id)],
    );
  }

  Act? _scrollable() {
    final lists = find
        .byType(Scrollable)
        .hitTestable()
        .evaluate()
        .where(
          (e) => (e.widget as Scrollable).axisDirection == AxisDirection.down,
        )
        .toList();
    if (lists.isEmpty) return null;
    final list = lists[random.nextInt(lists.length)];
    final at = _centre(list);
    final dy = (random.nextDouble() * 2 - 1) * 700;
    return Act('scroll ${dy.round()}', () async {
      // A short drag is a tap.
      if (dy.abs() < kTouchSlop) _touchAt(at);
      await tester.dragFrom(at, Offset(0, dy));
    });
  }

  /// Everything a finger can reach now, by kind.
  Map<String, List<Element>> _targets() {
    final text = _text;
    final seen = <String>{};
    bool fresh(Element e) {
      final at = _centre(e);
      return seen.add('${at.dx.round()},${at.dy.round()}');
    }

    List<Element> reach<T extends Widget>(bool Function(T widget) on) => find
        .byType(T)
        .hitTestable()
        .evaluate()
        .where((e) => on(e.widget as T) && fresh(e))
        .toList();

    return <String, List<Element>>{
      'button': reach<KitButton>(
        (w) =>
            w.onPressed != null &&
            !w.busy &&
            // Needs the phone's real share sheet and a real picture.
            w.label != text.shareNow,
      ),
      'tile': reach<ImageTile>((w) => w.onTap != null || w.onHold != null),
      'shelf': reach<ShelfTile>((w) => w.onTap != null),
      'row': reach<ListTile>(
        (w) =>
            w.onTap != null &&
            w.enabled &&
            // The list of licences reads files outside the test.
            !(w.title is Text &&
                (w.title! as Text).data == text.settingsLicences),
      ),
      'icon': reach<IconButton>((w) => w.onPressed != null),
      'link': reach<TextButton>((w) => w.onPressed != null),
    };
  }

  Act _tap(String kind, Element target) {
    final text = _text;
    final at = _centre(target);
    final twice = random.nextInt(10) == 0;
    final widget = target.widget;
    final label = switch (widget) {
      KitButton(:final label) => '"$label"',
      ShelfTile(:final title) => '"$title"',
      ListTile(title: Text(:final data)) => '"$data"',
      ImageTile() => _idOf(target) ?? 'tile',
      IconButton(:final tooltip) => tooltip ?? 'icon',
      _ => _words(target).take(1).join(),
    };
    Gate? gate;
    final problems = <String>[];

    // Nothing may move away under a finger: after a tap on an image, the
    // image is where it was.
    List<String> Function()? jumped;
    if (widget is ImageTile && widget.onTap != null && !twice) {
      final id = _idOf(target);
      final before = tester.getRect(_the(target));
      final where = _reviewAround(target);
      jumped = () {
        final now = find
            .byType(ImageTile)
            .evaluate()
            .where((e) => _idOf(e) == id && _reviewAround(e) == where);
        if (now.isEmpty) return const <String>[];
        final rect = tester.getRect(_the(now.first));
        final moved = rect.top - before.top;
        return <String>[
          if (moved.abs() > 1)
            'jump: after a tap on $id the grid moved ${moved.round()} px '
                'under the finger, on ${_shelfName(where)}',
        ];
      };
    }

    if (widget is KitButton) {
      final sheet = _above<KitSheet>(target);
      if (widget.label == text.reviewMove && sheet != null) {
        // The question "Move N images to the bin?" and the shelf behind it.
        final screens = find.byType(ReviewScreen).evaluate().toList();
        final review = screens.isEmpty ? null : _reviewIn(screens.last);
        if (review == null) {
          problems.add('question: a question to move with no shelf behind it');
          gate = const Gate(Allowed.move);
        } else {
          final seen = _visibleTicks(review);
          final n = seen.length;
          final title = (review.isVideos
              ? text.videosConfirmTitle
              : text.confirmTitle)(n, text.number(n));
          if (sheet.title != title) {
            problems.add(
              'question: it asks "${sheet.title}", but $n are ticked in sight',
            );
          }
          gate = Gate(Allowed.move, ids: seen.keys.toSet());
        }
      } else if (widget.label == text.binRestoreAll) {
        gate = const Gate(Allowed.restore);
      } else if (widget.label == text.binEmptyNow) {
        gate = const Gate(Allowed.empty);
      } else {
        final restoreSome = RegExp(
          '^${RegExp.escape(text.binRestoreSome(7, '#'))}\$'.replaceAll(
            '#',
            r'[\d,]+',
          ),
        );
        if (restoreSome.hasMatch(widget.label) ||
            widget.label == text.binRestoreSome(1, text.number(1))) {
          final said = widget.label;
          gate = Gate(
            Allowed.restore,
            fits: (n) => said == text.binRestoreSome(n, text.number(n)),
          );
        }
      }
    }

    final act = Act(
      '${twice ? 'double-tap' : 'tap'} $kind $label',
      () async {
        _touchAt(at);
        await tester.tapAt(at);
        if (twice) {
          await tester.pump(const Duration(milliseconds: 60));
          // Whatever is under the finger now, which may have moved.
          _touchAt(at);
          await tester.tapAt(at);
        }
      },
      gate: gate,
      after: jumped,
    );
    act.problems.addAll(problems);
    return act;
  }

  // Looking -------------------------------------------------------------------

  Future<List<String>> _look() async {
    final problems = <String>[];
    final bin = await phone.trueBinState();
    if (bin.count != phone.inBin.length) {
      problems.add(
        'bin: the phone holds ${bin.count}, but the moves the person '
        'allowed leave ${phone.inBin.length}',
      );
    }
    for (final screen
        in find.byType(ReviewScreen, skipOffstage: false).evaluate()) {
      final review = _reviewIn(screen);
      if (review == null || review.isLoading) continue;
      checked++;
      final text = AppText.of(screen);
      final shown = <String, Finding>{
        for (final group in review.groups)
          for (final finding in group.items) finding.item.id: finding,
      };
      final mine = touched[review] ?? const <String>{};
      final where = review.isVideos ? 'Videos' : text.shelf(review.shelf!);
      for (final id in review.tickedIds) {
        final finding = shown[id];
        if (finding == null) {
          problems.add('hidden: $id is ticked on $where but not in its grid');
          continue;
        }
        final mayPick =
            finding.tickedInAdvance && !phone.broughtBack.contains(id);
        if (!mayPick && !mine.contains(id)) {
          problems.add(
            'ticked: ${_about(finding)} is ticked on $where, and the person '
            'never touched it',
          );
        }
      }
      if (!review.canPick) continue;
      final seen = _visibleTicks(review);
      final n = seen.length;
      final bytes = seen.values.fold(0, (sum, f) => sum + f.item.bytes);
      final words = _words(screen).toSet();
      final picked = (review.isVideos ? text.videosPicked : text.reviewPicked)(
        n,
        text.number(n),
      );
      if (!words.contains(picked)) {
        problems.add(
          'count: on $where "$picked" is not on the screen; $n ticks are '
          'in sight and the shelf counts ${review.tickedCount}',
        );
      } else if (n > 0 &&
          (review.tickedBytes != bytes || !words.contains(text.size(bytes)))) {
        problems.add(
          'size: $where says ${text.size(review.tickedBytes)}, the ticks in '
          'sight are ${text.size(bytes)}',
        );
      }
      _walk(screen, (e) {
        if (e.widget case final ImageTile tile) {
          final id = _idOf(e);
          if (id != null && tile.ticked != review.isTicked(id)) {
            problems.add(
              'tile: the tile of $id on $where shows '
              '${tile.ticked ? 'a tick' : 'no tick'}, but it is '
              '${review.isTicked(id) ? '' : 'not '}ticked',
            );
          }
        }
      });
    }
    return problems;
  }

  /// The ticks in the grid, which the person can reach by scrolling.
  Map<String, Finding> _visibleTicks(ReviewController review) =>
      <String, Finding>{
        for (final group in review.groups)
          for (final finding in group.items)
            if (review.isTicked(finding.item.id)) finding.item.id: finding,
      };

  static String _about(Finding f) => <String>[
    f.item.id,
    f.shelf.name,
    'confidence ${f.confidence}',
    if (f.guards.isNotEmpty) 'guards ${f.guards.map((g) => g.name).join('+')}',
    if (f.isBestCopy) 'the copy that stays',
  ].join(', ');

  // Reading the screen --------------------------------------------------------

  static Finder _the(Element e) =>
      find.byElementPredicate((x) => identical(x, e));

  Offset _centre(Element e) => tester.getCenter(_the(e));

  static String _shelfName(ReviewController? review) => switch (review) {
    null => 'no shelf',
    ReviewController(isVideos: true) => 'videos',
    ReviewController(:final shelf?) => shelf.name,
    _ => 'a shelf',
  };

  /// Notes the image under a finger that is about to touch the screen: a tile
  /// in a grid, the image of the large view, or the image of one by one.
  void _touchAt(Offset at) {
    for (final entry in tester.hitTestOnBinding(at).path) {
      final target = entry.target;
      if (target is! RenderObject) continue;
      final creator = target.debugCreator;
      if (creator is! DebugCreator) continue;
      final element = creator.element;
      Element? tile;
      ReviewController? review;
      void look(Element e) {
        final widget = e.widget;
        if (widget is ImageTile) tile ??= e;
        if (widget is LargeView) {
          (touched[widget.review] ??= <String>{}).add(widget.finding.item.id);
        }
        if (widget is SwipeScreen) {
          if (widget.session.current case final Finding current?) {
            (touched[widget.review] ??= <String>{}).add(current.item.id);
          }
        }
        if (widget is ReviewScreen && tile != null) {
          review = _reviewIn(e);
          final id = _idOf(tile!);
          if (review != null && id != null) {
            (touched[review!] ??= <String>{}).add(id);
          }
        }
      }

      look(element);
      element.visitAncestorElements((e) {
        look(e);
        return true;
      });
      return;
    }
  }

  static void _walk(Element root, void Function(Element) visit) {
    void down(Element e) {
      visit(e);
      e.visitChildren(down);
    }

    root.visitChildren(down);
  }

  static List<String> _words(Element root) {
    final words = <String>[];
    _walk(root, (e) {
      switch (e.widget) {
        case Text(:final data?):
          words.add(data);
        case RichText(:final text):
          words.add(text.toPlainText());
      }
    });
    return words;
  }

  static ReviewController? _reviewIn(Element screen) {
    ReviewController? found;
    _walk(screen, (e) {
      if (found != null) return;
      if (e.widget case ListenableBuilder(
        listenable: final ReviewController review,
      )) {
        found = review;
      }
    });
    return found;
  }

  static ReviewController? _reviewAround(Element e) {
    Element? screen;
    e.visitAncestorElements((a) {
      if (a.widget is ReviewScreen) {
        screen = a;
        return false;
      }
      return true;
    });
    return screen == null ? null : _reviewIn(screen!);
  }

  static T? _above<T extends Widget>(Element e) {
    T? found;
    e.visitAncestorElements((a) {
      if (a.widget is T) {
        found = a.widget as T;
        return false;
      }
      return true;
    });
    return found;
  }

  /// A tile's image id, from the key of the tile around it.
  static String? _idOf(Element e) {
    if (e.widget.key case ValueKey<String>(:final value)) return value;
    String? id;
    e.visitAncestorElements((a) {
      if (a.widget.key case ValueKey<String>(:final value)) {
        id = value;
        return false;
      }
      return true;
    });
    return id;
  }
}
