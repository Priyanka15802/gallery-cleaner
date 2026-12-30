import 'package:contracts/contracts.dart';
import 'package:engine/engine.dart';
import 'package:material_ui/material_ui.dart';

import 'hard_run.dart';
import 'iphone_run.dart';
import 'lab_page.dart';
import 'own_photos_run.dart';
import 'people_run.dart';
import 'speed_page.dart';
import 'text_run.dart';
import 'video_run.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final time = TextRunPage.timeFromScript();
  final Widget? run;
  if (time != null) {
    run = TextRunPage(time: time);
  } else if (HardRunPage.isWanted) {
    run = const HardRunPage();
  } else if (PeopleRunPage.isWanted) {
    run = const PeopleRunPage();
  } else if (PeopleRunPage.postersAreWanted) {
    run = const PeopleRunPage(posters: true);
  } else if (PeopleRunPage.newsIsWanted) {
    run = const PeopleRunPage(news: true);
  } else if (PeopleRunPage.lookIsWanted) {
    run = const PeopleRunPage(look: true);
  } else if (OwnPhotosRunPage.isWanted) {
    run = const OwnPhotosRunPage();
  } else if (VideoRunPage.isWanted) {
    run = const VideoRunPage();
  } else if (SpeedPage.isWanted) {
    final engine = RealEngine();
    await nameSearch(engine);
    run = SpeedPage(engine: engine, startNow: true);
  } else {
    run = await IphoneRunPage.ifWanted();
  }
  final real = RealEngine();
  if (run == null) await nameSearch(real);
  runApp(
    run == null
        ? LabApp(real: real, pretend: FakeEngine())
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
