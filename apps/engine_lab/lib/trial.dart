// Trial only.
// ignore_for_file: avoid_print, implementation_imports
import 'dart:convert';
import 'dart:io';

import 'package:engine/src/guards/safety_reader.dart';
import 'package:engine/src/text/text_messages.g.dart';

const String home = '/data/user/0/app.shuddhify.engine_lab/files/trial';

int _cpuMs() {
  final parts = File('/proc/self/stat').readAsStringSync().split(') ').last;
  final f = parts.split(' ');
  return (int.parse(f[11]) + int.parse(f[12])) * 10;
}

Object _pss() {
  try {
    return RegExp(r'Pss:\s+(\d+)')
        .firstMatch(File('/proc/self/smaps_rollup').readAsStringSync())!
        .group(1)!;
  } catch (e) {
    return '$e';
  }
}

Future<void> trial() async {
  final files =
      Directory('$home/gallery')
          .listSync(recursive: true)
          .whereType<File>()
          .map((f) => f.path)
          .toList()
        ..sort();
  final sample = [for (var i = 0; i < files.length; i += 6) files[i]];
  final api = TextApi();
  Future<double> run(
    List<String> paths,
    int lanes,
    Future<void> Function(String) one,
  ) async {
    var next = 0;
    final clock = Stopwatch()..start();
    Future<void> lane() async {
      while (next < paths.length) {
        await one(paths[next++]);
      }
    }

    await Future.wait([for (var i = 0; i < lanes; i++) lane()]);
    return clock.elapsedMilliseconds / paths.length;
  }

  final safety = SafetyReader();
  await run(sample.take(12).toList(), 4, (p) async {
    await api.readText('${Uri.file(p)}', 800004);
    await safety.read('${Uri.file(p)}');
  });
  print('TRIAL_RUN warm, ${sample.length} images, pss ${_pss()} KB');
  for (final (readers, lanes, pixels) in [
    (1, 1, 800000),
    (1, 2, 800000),
    (2, 2, 800000),
    (2, 3, 800000),
    (3, 3, 800000),
    (4, 4, 800000),
    (4, 5, 800000),
    (1, 2, 500000),
    (1, 2, 300000),
    (1, 2, 1200000),
  ]) {
    final read = <String>[];
    final cpu = _cpuMs();
    final each = await run(sample, lanes, (p) async {
      final lines = await api.readText('${Uri.file(p)}', pixels + readers);
      read.add(
        jsonEncode({
          'path': p,
          'text': lines?.map((l) => l.text).join('\n'),
        }),
      );
    });
    print(
      'TRIAL_RUN readers $readers lanes $lanes pixels $pixels: '
      '${each.toStringAsFixed(0)} ms each, '
      'cpu ${((_cpuMs() - cpu) / sample.length).toStringAsFixed(0)} ms each, '
      'pss ${_pss()} KB',
    );
    File('$home/read-$readers-$lanes-$pixels.jsonl')
        .writeAsStringSync(read.join('\n'));
  }
  for (final lanes in [1, 2]) {
    final cpu = _cpuMs();
    final each = await run(sample, lanes, (p) => safety.read('${Uri.file(p)}'));
    print(
      'TRIAL_RUN faces lanes $lanes: ${each.toStringAsFixed(0)} ms each, '
      'cpu ${((_cpuMs() - cpu) / sample.length).toStringAsFixed(0)} ms each',
    );
  }
  print('TRIAL_RUN finished');
}
