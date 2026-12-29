// The lab looks behind the engine's public face on purpose.
// ignore_for_file: implementation_imports
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:contracts/contracts.dart';
import 'package:engine/engine.dart';
import 'package:engine/src/guards/safety_facts.dart';
import 'package:engine/src/guards/safety_messages.g.dart';
import 'package:engine/src/guards/safety_reader.dart';
import 'package:engine/src/iphone/iphone_messages.g.dart';
import 'package:engine/src/iphone/iphone_video_messages.g.dart';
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
    if (Platform.isAndroid) {
      for (final f in all) {
        _say('looks ${names[f.item.id]}: ${await _looks(f.item.id)}');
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

  /// What the phone says about some of the still pictures.
  static Future<String> _looks(String id) async {
    final said = <String>[];
    for (final place in <double?>[null, 0.02, 0.5, 0.97]) {
      final uri = 'content://media/external/video/media/${stillOf(id, place)}';
      final row = await SafetyReader().read(uri);
      if (row == null) {
        said.add('$place cannot be opened');
        continue;
      }
      final facts = SafetyFacts.fromPhone(row, keptByPerson: false);
      final closer = await SafetyApi().findPeople(uri, 1600, 0.1, 0.5, 0.6);
      final text = await TextReader().read(uri);
      said.add(
        '$place ${facts.look.flatShare.toStringAsFixed(2)}, '
        '${row.faces.length} and ${closer?.faces.length} faces, somebody '
        '${closer?.person.toStringAsFixed(2)} and '
        '${closer?.personInPart.toStringAsFixed(2)}, '
        '"${text?.text.replaceAll('\n', ' / ')}"'
        '${text?.seesUnread ?? false ? ' unread' : ''}',
      );
    }
    return said.join('; ');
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
