import 'dart:io';

import 'package:contracts/contracts.dart';
import 'package:engine/engine.dart';
import 'package:material_ui/material_ui.dart';

import 'describe.dart';
import 'shelf_scroll.dart';

/// For the notification of a search that goes on behind other apps.
Future<void> nameSearch(BehindApi engine) => engine.nameSearchBehind(
  channelName: 'Search',
  title: 'Looking for forwards',
  stop: 'Stop',
);

/// Scans as soon as the app opens, and once more for each tap on the screen. A
/// long press stops the scan.
/// `tool/hard_cases_on_emulator.sh` makes life hard for it meanwhile, and
/// follows the system log. `tool/iphone_hard_cases.sh` does so in the iPhone
/// simulator, and follows a file.
class HardRunPage extends StatefulWidget {
  const HardRunPage({this.out, super.key});

  /// A folder on the computer, in the iPhone simulator only.
  final String? out;

  static final File _mark = File(
    '/data/user/0/app.shuddhify.engine_lab/files/hard-run.txt',
  );

  /// True when the script has left its mark on the phone.
  static bool get isWanted => _mark.existsSync();

  /// True when the script also wants a notice at the end of the search.
  static bool get _wantsNotice =>
      isWanted && _mark.readAsStringSync().contains('tell');

  /// True when the search is to go on behind other apps.
  static bool get _goesOnBehind =>
      isWanted && _mark.readAsStringSync().contains('behind');

  /// True when a tap during the search is to scroll a shelf.
  static bool get _scrollsShelf =>
      isWanted && _mark.readAsStringSync().contains('shelf');

  @override
  State<HardRunPage> createState() => _HardRunPageState();
}

class _HardRunPageState extends State<HardRunPage> {
  final RealEngine _engine = RealEngine();
  String _status = 'Starting';
  bool _isRunning = false;
  final bool _hasShelf = HardRunPage._scrollsShelf;
  final GlobalKey<ShelfScrollState> _shelf = GlobalKey<ShelfScrollState>();
  bool _isScrolling = false;

  /// Changes only when the app was closed and opened again.
  final int _openSince = DateTime.now().millisecondsSinceEpoch;

  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // As the app does it. A notice of a search that is over then goes away.
    _lifecycle = AppLifecycleListener(onResume: RealReminders().searchNotice);
    _run();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _say(String text) {
    // The script reads this from the system log.
    // ignore: avoid_print
    print('HARD_RUN $text');
    if (widget.out != null) {
      File('${widget.out}/hard.txt')
          .writeAsStringSync('$text\n', mode: FileMode.append);
    }
    if (mounted) setState(() => _status = text);
  }

  Future<void> _run() async {
    if (_isRunning) return;
    _isRunning = true;
    try {
      // The number tells the script where this run begins in the log.
      final number = DateTime.now().millisecondsSinceEpoch;
      _say('start $number, access ${(await _engine.access()).name}');
      if (HardRunPage._goesOnBehind) {
        _say('behind ${await _engine.goesOnBehind()}');
        await nameSearch(_engine);
      }
      final clock = Stopwatch()..start();
      var hasFound = false;
      final sinceSaid = Stopwatch()..start();
      ScanProgress? last;
      Pace? pace;
      await for (final now in _engine.scan()) {
        if (_engine.pace != pace) {
          pace = _engine.pace;
          _say('pace ${pace.name}');
        }
        if (last?.stage == ScanStage.listing && now.stage == ScanStage.copies) {
          await _saySpace('while searching');
        }
        if (last == null) await _askForNotice();
        if (!hasFound && now.stage == ScanStage.reading) {
          hasFound = (await _engine.shelves()).any(
            (shelf) => shelf.shelf != Shelf.protected,
          );
          if (hasFound) {
            _say('first shelf after ${describeLong(clock.elapsed)}');
          }
        }
        final isNews = now.stage != last?.stage || now.isFinished;
        last = now;
        if (!isNews && sinceSaid.elapsedMilliseconds < 500) continue;
        sinceSaid.reset();
        _say('${now.stage.name} ${now.done} of ${now.total}');
      }
      _sayTimes();
      _say('notice after ${(await RealReminders().searchNotice()).name}');
      await _saySpace('at the end');
      // Whatever happened to the scan, the person can still look and clean.
      final shelves = await _engine.shelves();
      final shown = shelves.fold(0, (sum, shelf) => sum + shelf.count);
      // Behind another app nothing moves, and it would wait until the end of days.
      if (_hasShelf && _isSeen) await _scroll('without a search');
      final inBin = (await _engine.binState()).count;
      _say(
        'ended ${last?.stage.name}, $shown on the shelves, $inBin in the bin',
      );
    } catch (error) {
      _say('error: $error');
    } finally {
      _isRunning = false;
    }
  }

  bool get _isSeen =>
      WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;

  /// What the search has spent its time on so far.
  void _sayTimes() => _say(
    'times: ${<String>[for (final MapEntry(:key, value: (:count, :time)) in _engine.scanTimes.entries) '$key $count times, ${describeTime(time ~/ count)} each'].join('; ')}',
  );

  Future<void> _tapped() =>
      _hasShelf && _isRunning ? _scroll('while searching') : _run();

  Future<void> _scroll(String when) async {
    if (_isScrolling) return;
    _isScrolling = true;
    _sayTimes();
    try {
      _say('shelf $when: ${await _shelf.currentState?.scroll()}');
    } finally {
      _isScrolling = false;
    }
  }

  /// As if the person had tapped "Tell me when it's done" while it searches.
  Future<void> _askForNotice() async {
    final notices = RealReminders();
    _say('notice before ${(await notices.searchNotice()).name}');
    if (!HardRunPage._wantsNotice) return;
    final now = await notices.tellWhenDone(
      channelName: 'Search finished',
      title: 'Your search is done',
      body: 'Images picked for you to check: {count}.',
      bodyWithNone: 'Nothing is ticked for you.',
    );
    _say('notice now ${now.name}');
  }

  /// How long a person waits for it with this many images.
  Future<void> _saySpace(String when) async {
    final clock = Stopwatch()..start();
    final places = (await _engine.spaceBySource()).values;
    final took = describeTime(clock.elapsed);
    final count = places.fold(0, (sum, place) => sum + place.count);
    final bytes = places.fold(0, (sum, place) => sum + place.bytes);
    _say('space $when: $count images, ${describeSize(bytes)}, in $took');
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _tapped,
      onLongPress: _engine.cancelScan,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text('Open since $_openSince'),
            Text(_status),
            if (_hasShelf)
              Expanded(
                child: ShelfScroll(key: _shelf, engine: _engine),
              ),
          ],
        ),
      ),
    ),
  );
}
