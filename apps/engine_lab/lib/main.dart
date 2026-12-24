import 'package:contracts/contracts.dart';
import 'package:engine/engine.dart';
import 'package:material_ui/material_ui.dart';

import 'iphone_run.dart';
import 'lab_page.dart';

void main() {
  runApp(LabApp(real: RealEngine(), pretend: FakeEngine()));
}

class LabApp extends StatelessWidget {
  const LabApp({required this.real, required this.pretend, super.key});

  final EngineApi real;
  final EngineApi pretend;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Engine Lab',
    home: IphoneRunPage.part != null
        ? const IphoneRunPage()
        : LabPage(real: real, pretend: pretend),
  );
}
