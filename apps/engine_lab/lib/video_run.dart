// The lab looks behind the engine's public face on purpose.
// ignore_for_file: implementation_imports
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:contracts/contracts.dart';
import 'package:engine/engine.dart';
import 'package:engine/src/guards/safety_facts.dart';
import 'package:engine/src/guards/safety_reader.dart';
import 'package:engine/src/iphone/iphone_messages.g.dart';
import 'package:engine/src/iphone/iphone_video_messages.g.dart';
import 'package:engine/src/rules/decision_rules.dart';
import 'package:engine/src/rules/load_rule_book.dart';
import 'package:engine/src/scan/patience.dart';
import 'package:engine/src/scan/staged_scan.dart';
import 'package:engine/src/text/text_reader.dart';
import 'package:engine/src/videos/video_look.dart';
import 'package:engine/src/videos/video_messages.g.dart';
import 'package:material_ui/material_ui.dart';

import 'iphone_run.dart';

/// Looks at drawn greeting videos and the traps beside them, and says what the
/// engine takes each one for. `tool/video_greetings.py` makes the videos and
/// judges the answers.
class VideoRunPage extends StatefulWidget {
  const VideoRunPage({this.out, super.key});

  /// A folder on the computer, in the iPhone simulator only.
  final String? out;

  /// True when `tool/videos_on_emulator.sh` has left its mark on the phone.
  static bool get isWanted =>
      File('/data/user/0/app.shuddhify.engine_lab/files/video-run')
          .existsSync();

  @override
  State<VideoRunPage> createState() => _VideoRunPageState();
}

class _VideoRunPageState extends State<VideoRunPage> {
  final RealEngine _engine = RealEngine();
  String _status = 'Starting';

  static const Set<Reason> _greetings = {
    Reason.greetingText,
    Reason.festivalText,
    Reason.birthdayText,
    Reason.quoteText,
  };

  @override
  void initState() {
    super.initState();
    _run().catchError((Object e, StackTrace s) => _say('failed $e $s'));
  }

  void _say(String text) {
    // The script reads this from the system log.
    // ignore: avoid_print
    print('VIDEO_RUN $text');
    if (widget.out != null) {
      File('${widget.out}/greetings.txt')
          .writeAsStringSync('$text\n', mode: FileMode.append);
    }
    if (mounted) setState(() => _status = text);
  }

  Future<void> _run() async {
    _say('started');
    final names = Platform.isIOS ? await _prepare() : await _listed();
    final clock = Stopwatch()..start();
    final took = <int>[];
    int? listedAfter;
    await for (final now in _engine.scanVideos()) {
      if (now.stage == ScanStage.failed) throw StateError('The scan failed.');
      if (now.stage != ScanStage.reading && now.stage != ScanStage.done) {
        continue;
      }
      // The time since the last one belongs to the video looked at between them.
      if (listedAfter == null) {
        listedAfter = clock.elapsedMilliseconds;
      } else {
        took.add(clock.elapsedMilliseconds);
        if (took.length % 10 == 0) _say('${took.length} looked at');
      }
      clock.reset();
    }
    final all = await _engine.videos(limit: 5000);
    for (final f in all) {
      _say(
        jsonEncode({
          'name': names[f.item.id],
          'greeting': f.reasons.where(_greetings.contains).firstOrNull?.name,
          'ticked': f.tickedInAdvance,
        }),
      );
    }
    // Not on the slow machine, where this takes as long as the scan.
    if (Platform.isAndroid && Platform.numberOfProcessors > 2) {
      final rules = DecisionRules(await loadRuleBook());
      for (final f in all) {
        if (f.reasons.any(_greetings.contains)) continue;
        String? why;
        await VideoLook(
          _Stills(),
          rules,
          Patience(),
          onAnswer: (said) => why = said,
        ).lookAt(f.item);
        _say('why ${names[f.item.id]}: ${why?.replaceAll('\n', ' / ')}');
      }
    }
    final sum = took.fold(0, (sum, ms) => sum + ms);
    took.sort();
    _say('The list was there after $listedAfter ms');
    if (took.isNotEmpty) {
      _say(
        '${took.length} videos looked at in ${sum ~/ 1000} s: '
        '${sum ~/ took.length} ms each, half within ${took[took.length ~/ 2]} '
        'ms, 9 of 10 within ${took[took.length * 9 ~/ 10]} ms, '
        'the slowest ${took.last} ms',
      );
    }
    final again = Stopwatch()..start();
    await _engine.scanVideos().drain<void>();
    _say('Once more, with nothing new: ${again.elapsedMilliseconds} ms');
    _say('finished');
  }

  static Future<Map<String, String>> _listed() async => {
    for (final row in await VideoPhoneApi().list(null, 5000))
      '${row.id}': row.name,
  };

  /// A video that was sent has no telling name on an iPhone. The album is the
  /// sign.
  static Future<Map<String, String>> _prepare() async {
    final ids = await IphoneVideoApi().videoIds(null);
    final names = <String, String>{
      for (final row in await IphoneApi().images(ids, const {}))
        if (row.name case final name? when name.contains('-WA')) row.id: name,
    };
    final error = await IphoneRunPage.lab.invokeMethod<String>('prepare', {
      'dates': <String, int>{},
      'albums': {'WhatsApp': names.keys.toList()},
    });
    if (error != null) throw StateError(error);
    return names;
  }

  @override
  Widget build(BuildContext context) =>
      Scaffold(body: Center(child: Text(_status)));
}

/// As the engine opens them on an Android phone.
final class _Stills implements ImageSource {
  final SafetyReader _safety = SafetyReader();
  final TextReader _text = TextReader();

  static String _address(String id) =>
      'content://media/external/video/media/$id';

  @override
  Future<OpenedImage?> open(String id) async {
    final row = await _safety.read(_address(id));
    return row == null ? null : OpenedImage(row: row);
  }

  @override
  Future<ReadWords?> words(
    String id, {
    double top = 0,
    double bottom = 1,
  }) async {
    final found = await _text.read(_address(id), top: top, bottom: bottom);
    return found == null
        ? null
        : (text: found.text, seesUnread: found.seesUnread);
  }

  @override
  Future<CloserLook?> lookCloser(String id) => _safety.lookCloser(_address(id));

  @override
  Future<String?> contentKey(String id) async => null;

  @override
  Future<Uint8List?> thumbnail(String id, int size) async => null;
}
