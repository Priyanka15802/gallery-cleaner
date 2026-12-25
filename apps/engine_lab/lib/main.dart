import 'package:contracts/contracts.dart';
import 'package:engine/engine.dart';
import 'package:material_ui/material_ui.dart';

import 'lab_page.dart';
import 'speed_page.dart';
import 'text_run.dart';
import 'trial.dart';
import 'dart:io';

void main() {
  if (Directory('$home/gallery').existsSync()) {
    runApp(const MaterialApp(home: Text('Trial')));
    trial().catchError((Object e) => print('TRIAL_RUN failed: $e'));
    return;
  }
  final time = TextRunPage.timeFromScript();
  if (time != null) {
    runApp(MaterialApp(home: TextRunPage(time: time)));
    return;
  }
  if (SpeedPage.isWanted) {
    runApp(MaterialApp(home: SpeedPage(engine: RealEngine(), startNow: true)));
    return;
  }
  runApp(LabApp(real: RealEngine(), pretend: FakeEngine()));
}

class LabApp extends StatelessWidget {
  const LabApp({required this.real, required this.pretend, super.key});

  final EngineApi real;
  final EngineApi pretend;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Engine Lab',
    home: LabPage(real: real, pretend: pretend),
  );
}
