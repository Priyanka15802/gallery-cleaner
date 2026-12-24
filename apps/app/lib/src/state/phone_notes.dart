import 'package:shared_preferences/shared_preferences.dart';

/// Small things the app remembers between starts. They stay on the phone.
abstract interface class PhoneNotes {
  Future<String?> read(String key);

  /// Null forgets the note.
  Future<void> write(String key, String? value);

  /// Forgets every note.
  Future<void> forgetAll();
}

/// Kept by the phone, also after the app closes.
final class SavedNotes implements PhoneNotes {
  final SharedPreferencesAsync _saved = SharedPreferencesAsync();

  @override
  Future<String?> read(String key) => _saved.getString(key);

  @override
  Future<void> write(String key, String? value) =>
      value == null ? _saved.remove(key) : _saved.setString(key, value);

  @override
  Future<void> forgetAll() => _saved.clear();
}

/// Forgotten when the app closes. For tests.
final class MemoryNotes implements PhoneNotes {
  final Map<String, String> _notes = <String, String>{};

  @override
  Future<String?> read(String key) async => _notes[key];

  @override
  Future<void> write(String key, String? value) async {
    if (value == null) {
      _notes.remove(key);
    } else {
      _notes[key] = value;
    }
  }

  @override
  Future<void> forgetAll() async => _notes.clear();
}
