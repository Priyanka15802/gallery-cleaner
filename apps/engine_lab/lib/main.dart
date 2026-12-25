import 'package:contracts/contracts.dart';
import 'package:engine/engine.dart';
import 'package:material_ui/material_ui.dart';

import 'iphone_run.dart';
import 'lab_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final run = await IphoneRunPage.ifWanted();
  runApp(
    run == null
        ? LabApp(real: RealEngine(), pretend: FakeEngine())
        : MaterialApp(home: run),
  );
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
