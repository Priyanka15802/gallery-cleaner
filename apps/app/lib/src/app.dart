import 'dart:async';

import 'package:contracts/contracts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

import '../l10n/app_text.dart';
import 'app_scope.dart';
import 'brand.g.dart';
import 'routes.dart';
import 'state/app_settings.dart';
import 'state/bin_log.dart';
import 'state/phone_notes.dart';
import 'state/reminder_controller.dart';
import 'state/scan_controller.dart';

class GalleryApp extends StatefulWidget {
  const GalleryApp({
    required this.engine,
    required this.store,
    this.notes,
    this.reminders,
    this.locale,
    super.key,
  });

  final EngineApi engine;
  final StoreApi store;

  /// What the app remembers between starts. Null: only until it closes.
  final PhoneNotes? notes;

  /// Festival reminders. Null: this build has none, and nothing offers them.
  final ReminderApi? reminders;

  /// Only the first language. The person can change it afterwards.
  final Locale? locale;

  @override
  State<GalleryApp> createState() => _GalleryAppState();
}

class _GalleryAppState extends State<GalleryApp> {
  late final ScanController _scan = ScanController(widget.engine);
  late final PhoneNotes _notes = widget.notes ?? MemoryNotes();
  late final BinLog _binLog = BinLog(_notes);
  late final AppSettings _settings = AppSettings(_notes, locale: widget.locale);

  late final ReminderController _reminders = ReminderController(
    widget.reminders,
    widget.store,
  );

  @override
  void initState() {
    super.initState();
    // Waits a moment, so that nobody sees a flash of the wrong language.
    final binding = WidgetsBinding.instance..deferFirstFrame();
    unawaited(_settings.load().whenComplete(binding.allowFirstFrame));
  }

  @override
  void dispose() {
    _scan.dispose();
    _settings.dispose();
    _reminders.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppScope(
    engine: widget.engine,
    store: widget.store,
    notes: _notes,
    settings: _settings,
    reminders: _reminders,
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
        // Only the languages a person can choose, so that a phone set to a
        // language that is still waiting for its reader opens in English. A
        // test may still open one of those by name.
        supportedLocales: <Locale>[
          for (final code in languages.keys) Locale(code),
          if (_settings.locale case final Locale chosen
              when waitingForReader.containsKey(chosen.languageCode))
            chosen,
        ],
        onGenerateRoute: Routes.make,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: LargerText(
              MediaQuery.textScalerOf(context),
              _settings.textSize.factor,
            ),
          ),
          child: ReminderWords(reminders: _reminders, child: child!),
        ),
      ),
    ),
  );
}
