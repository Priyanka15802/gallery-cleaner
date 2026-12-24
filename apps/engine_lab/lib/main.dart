import 'package:contracts/contracts.dart';
import 'package:engine/engine.dart';
import 'package:material_ui/material_ui.dart';

import 'lab_page.dart';
import 'text_run.dart';

void main() {
  final settings = TextRunPage.settings();
  if (settings != null) {
    runApp(
      MaterialApp(
        home: TextRunPage(
          bench: settings['bench'] == '1',
          time: Duration(minutes: int.parse(settings['minutes'] ?? '0')),
        ),
      ),
    );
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
