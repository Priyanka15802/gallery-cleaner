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
import 'state/kept_photo.dart';
import 'state/phone_language.dart';
import 'state/phone_notes.dart';
import 'state/phone_tired.dart';
import 'state/reminder_controller.dart';
import 'state/scan_controller.dart';
import 'state/search_notice_controller.dart';

class GalleryApp extends StatefulWidget {
  const GalleryApp({
    required this.engine,
    required this.store,
    this.notes,
    this.reminders,
    this.phoneLanguage,
    this.locale,
    this.now = DateTime.now,
    super.key,
  });

  final EngineApi engine;
  final StoreApi store;

  /// What the app remembers between starts. Null: only until it closes.
  final PhoneNotes? notes;

  /// Festival reminders, and the notice when a search is done if it is a
  /// [SearchNoticeApi] too. Null: this build has none, and nothing offers them.
  final ReminderApi? reminders;

  /// The language the phone's own settings keep for this app. Null: none.
  final PhoneLanguage? phoneLanguage;

  /// Only the first language. The person can change it afterwards.
  final Locale? locale;

  /// What day it is. A test says so itself.
  final DateTime Function() now;

  @override
  State<GalleryApp> createState() => _GalleryAppState();
}

class _GalleryAppState extends State<GalleryApp> {
  late final PhoneNotes _notes = widget.notes ?? MemoryNotes();
  late final ScanController _scan = ScanController(
    widget.engine,
    _notes,
    now: () => widget.now(),
  );
  late final BinLog _binLog = BinLog(_notes);
  late final KeptPhotoController _keptPhoto = KeptPhotoController(
    widget.engine,
    _notes,
    () => widget.now(),
  );
  late final AppSettings _settings = AppSettings(
    _notes,
    locale: widget.locale,
    phone: widget.phoneLanguage,
  );

  late final ReminderController _reminders = ReminderController(
    widget.reminders,
    widget.store,
  );

  late final SearchNoticeController _notice = SearchNoticeController(
    widget.reminders,
    _scan,
  );

  late final AppLifecycleListener _lifecycle;

  /// Low battery or a warm phone: the moments that move stand still.
  final PhoneTired _tired = PhoneTired();

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () => unawaited(_settings.followPhone()),
    );
    _tired.start();
    // Waits a moment, so that nobody sees a flash of the wrong language.
    final binding = WidgetsBinding.instance..deferFirstFrame();
    unawaited(
      Future.wait(<Future<void>>[_settings.load(), _scan.load()])
          .whenComplete(binding.allowFirstFrame),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _tired.dispose();
    _notice.dispose();
    _keptPhoto.dispose();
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
    notice: _notice,
    scan: _scan,
    binLog: _binLog,
    keptPhoto: _keptPhoto,
    now: widget.now,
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
            // An iPhone's "Reduce Motion" has a sign of its own, which
            // nothing below asks for.
            disableAnimations:
                MediaQuery.disableAnimationsOf(context) ||
                MediaQuery.reduceMotionOf(context),
          ),
          child: ListenableBuilder(
            listenable: _tired,
            builder: (context, child) =>
                KitStill(tired: _tired.tired, child: child!),
            child: ReminderWords(
              reminders: _reminders,
              notice: _notice,
              scan: _scan,
              child: _ShortMessages(child: child!),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Keeps the messages at the lower edge as narrow as the pages on a large
/// screen.
class _ShortMessages extends StatelessWidget {
  const _ShortMessages({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final wide =
        MediaQuery.sizeOf(context).width > KitSpace.page + 2 * KitSpace.screen;
    return Theme(
      data: wide
          ? theme.copyWith(
              snackBarTheme: theme.snackBarTheme.copyWith(width: KitSpace.page),
            )
          : theme,
      child: child,
    );
  }
}
