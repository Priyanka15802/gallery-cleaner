// C40, finding 2 in docs/input/review_app_code.md. Copy to
// apps/app/test/c40_bin_list_kept_after_failed_read_test.dart and run with
// `flutter test test/c40_bin_list_kept_after_failed_read_test.dart` in
// apps/app.
//
// `BinLog._read` reads its four lists one by one and lets a list stay empty
// when the phone cannot read it. `BinLog._write` then writes all four. So one
// failed read, followed by the next move, replaces the list of images in the
// bin with the new ones only. The app can bring back only what is on that list,
// and on many Android phones the gallery's own bin does not show what this app
// moved (C31), so the earlier images can then be brought back by nobody.
import 'package:app/src/state/bin_log.dart';
import 'package:app/src/state/phone_notes.dart';
import 'package:flutter_test/flutter_test.dart';

/// The phone's notes, which fail to read one list once.
class _Flaky implements PhoneNotes {
  _Flaky(this._notes, this._failing);

  final PhoneNotes _notes;
  String? _failing;

  @override
  Future<String?> read(String key) async {
    if (key == _failing) {
      _failing = null;
      throw Exception('The phone could not read its notes this time.');
    }
    return _notes.read(key);
  }

  @override
  Future<void> write(String key, String? value) => _notes.write(key, value);

  @override
  Future<void> forgetAll() => _notes.forgetAll();
}

void main() {
  test('a list that could not be read is not written over', () async {
    final notes = MemoryNotes();
    // Yesterday: three images went to the bin.
    final yesterday = BinLog(notes);
    await yesterday.asking(<String>['a', 'b', 'c']);
    await yesterday.answered(
      moved: <String>['a', 'b', 'c'],
      notMoved: const <String>[],
    );

    // Today the phone cannot read that one list once, at the start.
    final today = BinLog(_Flaky(notes, 'moved_to_bin'));
    await today.asking(<String>['d']);
    await today.answered(moved: <String>['d'], notMoved: const <String>[]);

    expect(
      await BinLog(notes).ids(),
      containsAll(<String>['a', 'b', 'c', 'd']),
      reason:
          'a, b and c are still in the bin, but after one failed read the '
          'next move wrote the list again without them, so the app can never '
          'bring them back',
    );
  });
}
