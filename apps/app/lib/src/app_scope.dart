import 'package:contracts/contracts.dart';
import 'package:flutter/widgets.dart';

import 'state/app_settings.dart';
import 'state/bin_log.dart';
import 'state/kept_photo.dart';
import 'state/phone_notes.dart';
import 'state/reminder_controller.dart';
import 'state/scan_controller.dart';
import 'state/search_notice_controller.dart';

/// Hands the engine, the store and the shared state to every screen.
class AppScope extends InheritedWidget {
  const AppScope({
    required this.engine,
    required this.store,
    required this.notes,
    required this.settings,
    required this.reminders,
    required this.notice,
    required this.scan,
    required this.binLog,
    required this.keptPhoto,
    required this.now,
    required super.child,
    super.key,
  });

  final EngineApi engine;
  final StoreApi store;
  final PhoneNotes notes;
  final AppSettings settings;
  final ReminderController reminders;
  final SearchNoticeController notice;
  final ScanController scan;
  final BinLog binLog;
  final KeptPhotoController keptPhoto;

  /// What day it is. Only tests give another answer than the phone.
  final DateTime Function() now;

  /// What day it is. Only tests give another answer than the phone.
  final DateTime Function() now;

  /// These objects live as long as the app, so this may be called anywhere,
  /// also in `initState`.
  static AppScope of(BuildContext context) =>
      context.getInheritedWidgetOfExactType<AppScope>()!;

  @override
  bool updateShouldNotify(AppScope oldWidget) => false;
}
