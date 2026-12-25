import 'package:contracts/contracts.dart';
import 'package:engine/engine.dart';
import 'package:material_ui/material_ui.dart';

import 'hard_run.dart';
import 'lab_page.dart';
import 'speed_page.dart';
import 'text_run.dart';

void main() {
  final time = TextRunPage.timeFromScript();
  if (time != null) {
    runApp(MaterialApp(home: TextRunPage(time: time)));
    return;
  }
  if (HardRunPage.isWanted) {
    runApp(const MaterialApp(home: HardRunPage()));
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
