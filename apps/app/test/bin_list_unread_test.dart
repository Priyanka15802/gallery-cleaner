import 'package:app/src/state/bin_log.dart';
import 'package:app/src/state/phone_notes.dart';
import 'package:flutter_test/flutter_test.dart';

/// The phone's notes, some of which cannot be read for a while.
class _Unreadable implements PhoneNotes {
  _Unreadable(this._notes, this.failing);

  final PhoneNotes _notes;
  final Set<String> failing;

  @override
  Future<String?> read(String key) async => failing.contains(key)
      ? throw Exception('The phone could not read its notes.')
      : _notes.read(key);

  @override
  Future<void> write(String key, String? value) => _notes.write(key, value);

  @override
  Future<void> forgetAll() => _notes.forgetAll();
}

void main() {
  late MemoryNotes notes;
  late _Unreadable phone;
  late BinLog today;

  setUp(() async {
    notes = MemoryNotes();
    final yesterday = BinLog(notes);
    await yesterday.asking(<String>['a', 'b', 'c'], videos: true);
    await yesterday.answered(moved: <String>['a', 'b', 'c'], notMoved: []);
    phone = _Unreadable(notes, <String>{'moved_to_bin'});
    today = BinLog(phone);
  });

  test('a list that stays unreadable is left as it was saved', () async {
    await today.asking(<String>['d']);
    await today.answered(moved: <String>['d'], notMoved: []);
    expect(await BinLog(notes).ids(), <String>['a', 'b', 'c']);
    expect(await BinLog(notes).videoIds(), <String>{'a', 'b', 'c'});

    // The oldest still stand first once it can be read.
    phone.failing.clear();
    expect(await today.ids(), <String>['a', 'b', 'c', 'd']);
  });

  test('what was brought back meanwhile does not return to the list', () async {
    await today.restored(<String>['b']);
    phone.failing.clear();
    expect(await today.ids(), <String>['a', 'c']);
    await today.asking(<String>['d']);
    expect(await BinLog(notes).ids(), <String>['a', 'c']);
    expect(await BinLog(notes).broughtBack(), <String>{'b'});
  });

  test('an empty bin and an erase also hold for an unread list', () async {
    await today.binIsEmpty();
    expect(await BinLog(notes).ids(), isEmpty);

    await BinLog(notes).answered(moved: <String>['e'], notMoved: []);
    final again = BinLog(phone);
    await again.clear();
    phone.failing.clear();
    expect(await again.ids(), isEmpty);
    expect(await BinLog(notes).ids(), isEmpty);
  });

  test('nothing is dropped while a list is unread', () async {
    await today.dropOldest(1, (_) async => false);
    phone.failing.clear();
    expect(await today.ids(), <String>['a', 'b', 'c']);
  });

  group('what the phone deleted by itself', () {
    late BinLog log;

    setUp(() async {
      log = BinLog(MemoryNotes());
      await log.asking(<String>['a', 'b', 'c', 'x', 'y']);
      await log.answered(moved: <String>['a', 'b', 'c'], notMoved: []);
    });

    Future<void> phoneHas(int count, Set<String> ids) =>
        log.dropOldest(count, (id) async => ids.contains(id));

    test(
      'goes, and unconfirmed ones stay while they explain nothing',
      () async {
        await phoneHas(2, <String>{'b', 'c', 'y'});
        expect(await log.ids(), <String>['b', 'c']);
        expect(await log.unconfirmed(), <String>['x', 'y']);
      },
    );

    test('goes together with an unconfirmed one that is gone', () async {
      await log.answered(moved: <String>['d'], notMoved: []);
      // The bin holds c, d and y.
      await phoneHas(3, <String>{'c', 'd', 'y'});
      expect(await log.ids(), <String>['c', 'd']);
      expect(await log.unconfirmed(), <String>['y']);
    });

    test('stays when the count is not explained', () async {
      // x and y are both on the phone, only one of them in the bin.
      await phoneHas(2, <String>{'c', 'x', 'y'});
      expect(await log.ids(), <String>['a', 'b', 'c']);
      expect(await log.unconfirmed(), <String>['x', 'y']);
    });
  });
}
