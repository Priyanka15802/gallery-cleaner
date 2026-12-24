import 'phone_notes.dart';

/// Whether the phone may show a notice after a festival.
enum ReminderState {
  off,
  on,

  /// The person wants notices, but the phone does not let this app show them.
  blocked,
}

/// Festival reminders, with the same calls as `ReminderApi` in the contract
/// request of 25 December (pull request 22). Once the owner has merged that,
/// the contract's own takes this one's place. The names differ, so that both
/// can exist for a while.
abstract interface class PhoneReminders {
  Future<ReminderState> status();

  /// Asks the person to allow notices if the phone can still ask. The words
  /// are kept for later, so call this again when the language changes.
  /// `{count}` in [body] becomes the number of new images.
  Future<ReminderState> turnOn({
    required String channelName,
    required String title,
    required String body,
    required String bodyWithoutCount,
  });

  Future<void> turnOff();
}

/// Remembers the choice and never shows a notice.
final class PretendReminders implements PhoneReminders {
  PretendReminders(this._notes, {this.phoneAllows = true});

  static const String _key = 'pretend_reminders';

  final PhoneNotes _notes;

  /// What the person answers when the phone asks. Change it later to act out a
  /// visit to the phone's settings.
  bool phoneAllows;

  @override
  Future<ReminderState> status() async => await _notes.read(_key) == null
      ? ReminderState.off
      : phoneAllows
      ? ReminderState.on
      : ReminderState.blocked;

  @override
  Future<ReminderState> turnOn({
    required String channelName,
    required String title,
    required String body,
    required String bodyWithoutCount,
  }) async {
    await _notes.write(_key, 'on');
    return status();
  }

  @override
  Future<void> turnOff() => _notes.write(_key, null);
}
