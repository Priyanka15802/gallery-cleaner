import 'dart:io';

import 'package:engine/engine.dart';
import 'package:flutter/widgets.dart';

import 'say.dart';

/// Not a test of its own: it could not outlive its screen.
/// `tool/bin_on_emulator.sh` writes numbers of images into the app's folder,
/// opens this, and closes the screen while the phone asks about them.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SizedBox());
  final engine = RealEngine();
  say('opened, ${(await engine.binState()).count} in the bin');
  final list = File('${Directory.systemTemp.path}/ids');
  if (!list.existsSync()) return;
  final ids = list.readAsStringSync().trim().split(',');
  list.deleteSync();
  final result = await engine.moveToBin(ids);
  say(
    'answered, ${result.changedIds.length} moved, '
    '${result.failedIds.length} failed',
  );
}
