import 'package:contracts/contracts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

import '../l10n/app_text.dart';
import 'app_scope.dart';
import 'brand.g.dart';
import 'routes.dart';
import 'state/app_settings.dart';
import 'state/bin_log.dart';
import 'state/scan_controller.dart';

class GalleryApp extends StatefulWidget {
  const GalleryApp({
    required this.engine,
    required this.store,
    this.locale,
    super.key,
  });

  final EngineApi engine;
  final StoreApi store;

  /// Only the first language. The person can change it afterwards.
  final Locale? locale;

  @override
  State<GalleryApp> createState() => _GalleryAppState();
}

class _GalleryAppState extends State<GalleryApp> {
  late final AppSettings _settings = AppSettings()..locale = widget.locale;
  late final ScanController _scan = ScanController(widget.engine);
  final BinLog _binLog = BinLog();

  @override
  void dispose() {
    _scan.dispose();
    _settings.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppScope(
    engine: widget.engine,
    store: widget.store,
    settings: _settings,
    scan: _scan,
    binLog: _binLog,
    child: ListenableBuilder(
      listenable: _settings,
      builder: (context, _) => MaterialApp(
        title: Brand.name,
        debugShowCheckedModeBanner: false,
        theme: kitTheme(Brightness.light),
        darkTheme: kitTheme(Brightness.dark),
        locale: _settings.locale,
        localizationsDelegates: AppText.localizationsDelegates,
        supportedLocales: AppText.supportedLocales,
        onGenerateRoute: Routes.make,
      ),
    ),
  );
}
