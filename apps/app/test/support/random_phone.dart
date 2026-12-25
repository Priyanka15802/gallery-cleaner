import 'dart:async';
import 'dart:math';

import 'package:app/src/pretend_gallery.dart';
import 'package:contracts/contracts.dart';

/// What the person has just pressed, and so what the phone may now do.
enum Allowed { move, restore, empty }

/// The person's press that lets the phone change the bin, and what they saw
/// when they pressed.
class Gate {
  const Gate(this.allowed, {this.ids, this.fits});

  final Allowed allowed;

  /// For a move: exactly the ticks the person could see in the grid.
  final Set<String>? ids;

  /// For bringing back: whether the button's words fit this many.
  final bool Function(int count)? fits;
}

/// The pretend engine, watched. It knows exactly what went into the bin and
/// what came out, and notes every change the person did not ask for.
///
/// The phone's own confirmation box answers by [random]: now and then the
/// person says no there, and now and then the phone refuses a few images.
class RandomPhone extends PretendGallery {
  RandomPhone(
    this.random, {
    super.count,
    super.startAccess,
    super.answer,
    Duration tick = Duration.zero,
    this.flaky = false,
  }) : _pause = tick > _beat ? tick - _beat : Duration.zero,
       super(tick: tick > _beat ? _beat : tick);

  /// A slow phone waits this long between two steps of its search, but hears
  /// the person's Stop within a [_beat], as the real engine does.
  final Duration _pause;
  static const Duration _beat = Duration(seconds: 1);
  bool _stopAsked = false;

  final Random random;

  /// Reading a page of a shelf or the bin fails now and then.
  final bool flaky;

  /// Set by the test for the one step in which the person pressed a button
  /// that may change the bin. Null at every other moment.
  Gate? gate;

  /// What went wrong since the last look, in words.
  final List<String> problems = <String>[];

  /// In the bin, as far as the phone said.
  final Set<String> inBin = <String>{};

  /// Brought back by the person since the app's data was last erased.
  final Set<String> broughtBack = <String>{};

  /// Every answer of the phone's own box, for the report.
  int phoneYes = 0;
  int phoneNo = 0;

  /// How often the phone was asked to move, bring back and empty.
  int moves = 0;
  int restores = 0;
  int empties = 0;

  /// Searches the app started and the person stopped.
  int scans = 0;
  int stops = 0;

  /// Searches the phone went on with while it charged, with the app closed,
  /// and their steps.
  int chargeRuns = 0;
  int chargeSteps = 0;

  /// A search was started and has neither ended nor been stopped by the
  /// person. Only then does the phone go on with it while it charges.
  bool unfinished = false;

  @override
  Stream<ScanProgress> scan({bool fresh = false}) async* {
    scans++;
    unfinished = true;
    _stopAsked = false;
    await for (final progress in super.scan(fresh: fresh)) {
      if (progress.stage == ScanStage.done) unfinished = false;
      yield progress;
      for (var waited = Duration.zero; waited < _pause; waited += _beat) {
        if (_stopAsked) break;
        await Future<void>.delayed(_beat);
      }
    }
  }

  @override
  Future<void> cancelScan() {
    stops++;
    _stopAsked = true;
    // The person's Stop ends the plan to go on while the phone charges.
    unfinished = false;
    return super.cancelScan();
  }

  /// The phone charges while the app is closed, and goes on with an
  /// unfinished search by itself for at most [time], as the real engine's
  /// `FinishSearchService` does. It stops when the app opens again.
  /// [wait] lets time pass.
  Future<void> searchWhileClosed(
    Future<void> Function(Duration) wait,
    Duration time,
  ) async {
    if (!unfinished) return;
    chargeRuns++;
    var over = false;
    final search = super.scan().listen(
      (progress) {
        chargeSteps++;
        if (progress.stage == ScanStage.done) unfinished = false;
      },
      onError: (Object _) => over = true,
      onDone: () => over = true,
    );
    const slice = Duration(milliseconds: 500);
    for (var left = time; !over && left > Duration.zero; left -= slice) {
      await wait(slice);
    }
    if (over) return;
    // The app opens: the phone's own search ends first.
    var ended = false;
    unawaited(search.cancel().whenComplete(() => ended = true));
    for (var i = 0; !ended && i < 40; i++) {
      await wait(slice);
    }
  }

  bool _phoneSaysNo() {
    personSaysNo = random.nextInt(100) < 15;
    personSaysNo ? phoneNo++ : phoneYes++;
    return personSaysNo;
  }

  @override
  Future<List<Finding>> findings(
    Shelf shelf, {
    int offset = 0,
    int limit = 120,
    String? festivalKey,
  }) async {
    if (flaky && offset > 0 && random.nextInt(4) == 0) {
      throw Exception('the phone did not answer');
    }
    return super.findings(
      shelf,
      offset: offset,
      limit: limit,
      festivalKey: festivalKey,
    );
  }

  /// The bin as it is, never failing.
  Future<BinState> trueBinState() => super.binState();

  @override
  Future<BinState> binState() async {
    if (flaky && random.nextInt(20) == 0) {
      throw Exception('the phone did not answer');
    }
    return super.binState();
  }

  @override
  Future<BinResult> moveToBin(List<String> ids) async {
    moves++;
    final gate = this.gate;
    if (gate == null || gate.allowed != Allowed.move) {
      problems.add(
        'moved: the phone was asked to move ${ids.length} without a '
        'confirmed question (${_few(ids)})',
      );
    } else if (gate.ids case final Set<String> seen?) {
      final asked = ids.toSet();
      if (asked.length != ids.length ||
          !asked.containsAll(seen) ||
          !seen.containsAll(asked)) {
        problems.add(
          'moved-other: the person saw ${seen.length} ticked, the phone was '
          'asked about ${ids.length}; not seen: '
          '${_few(asked.difference(seen))}, seen but left out: '
          '${_few(seen.difference(asked))}',
        );
      }
    }
    if (_phoneSaysNo()) return super.moveToBin(ids);
    // Now and then the phone keeps a few where they are.
    final refused = <String>{
      if (random.nextInt(10) == 0)
        for (final id in ids)
          if (random.nextInt(5) == 0) id,
    };
    final result = await super.moveToBin(
      ids.where((id) => !refused.contains(id)).toList(),
    );
    inBin.addAll(result.changedIds);
    return BinResult(
      changedIds: result.changedIds,
      failedIds: <String>[...result.failedIds, ...refused],
      bytes: result.bytes,
    );
  }

  @override
  Future<BinResult> restoreFromBin(List<String> ids) async {
    restores++;
    final gate = this.gate;
    if (gate == null || gate.allowed != Allowed.restore) {
      problems.add(
        'restored: ${ids.length} brought back without the person asking',
      );
    } else if (gate.fits case final fits? when !fits(ids.length)) {
      problems.add(
        'restored-other: the phone was asked to bring back ${ids.length}, '
        'which is not what the button said',
      );
    }
    _phoneSaysNo();
    final result = await super.restoreFromBin(ids);
    inBin.removeAll(result.changedIds);
    broughtBack.addAll(result.changedIds);
    return result;
  }

  @override
  Future<BinResult> emptyBin() async {
    empties++;
    final gate = this.gate;
    if (gate == null || gate.allowed != Allowed.empty) {
      problems.add('emptied: the bin was emptied without the person asking');
    }
    _phoneSaysNo();
    final result = await super.emptyBin();
    inBin.removeAll(result.changedIds);
    return result;
  }

  @override
  Future<void> wipeAppData() async {
    // The app forgets what the person brought back, by their own wish.
    broughtBack.clear();
    return super.wipeAppData();
  }

  static String _few(Iterable<String> ids) {
    final list = ids.toList();
    final shown = list.take(5).join(', ');
    return list.length > 5 ? '$shown and ${list.length - 5} more' : shown;
  }
}
