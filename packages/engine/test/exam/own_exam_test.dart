import 'dart:io';
import 'dart:math';

import 'package:contracts/contracts.dart';
import 'package:engine/engine.dart';
import 'package:engine/src/guards/safety_facts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../scan/fake_phone.dart';

void main() {
  setUpAll(sqfliteFfiInit);

  final day = DateTime(2026, 6, 10);
  final thatDay = ExamDays.oneDay(day);

  FakePhone phoneWith(Map<int, FakeImage> images) {
    final phone = FakePhone(images);
    addTearDown(phone.throwAway);
    return phone;
  }

  Future<OwnExam> begun(FakePhone phone, {int most = 100}) async {
    final exam = phone.engine().ownExam;
    await exam.list();
    await exam.begin(thatDay, most, random: Random(1));
    expect((await exam.search().last).stage, ScanStage.done);
    return exam;
  }

  /// One image for every place, a forward and an own one each.
  FakePhone everyPlace() => phoneWith({
    for (final (add, name) in <(int, String)>[(0, 'a'), (10, 'b')]) ...{
      add + 1: FakeImage(words: 'Good Morning\nHave a nice day $name'),
      add + 2: FakeImage(words: 'Good Morning zorp blick frund snarv $name')
        ..closer = const CloserLook(),
      add + 3: FakeImage(words: 'Good Night')
        ..closer = const CloserLook(showsPerson: true),
      add + 4: FakeImage(words: 'Good Morning Jai Shri Ram'),
      add + 5: FakeImage(words: 'Good Morning. Tax Invoice GSTIN'),
      add + 6: FakeImage(words: ''),
      add + 7: FakeImage(words: null),
    },
  });

  test('counts its own images from the first moment on, also on a phone that '
      'lists slowly', () async {
    final phone = phoneWith({
      for (var id = 1; id <= 400; id++)
        // Half of them share their size with one that is not in the exam.
        id: FakeImage(words: 'Good Morning $id', bytes: id ~/ 2, pattern: id),
    });
    final exam = phone.engine().ownExam;
    await exam.list();
    await exam.begin(thatDay, 75, random: Random(1));
    phone.beforeListing = (_) =>
        Future<void>.delayed(const Duration(milliseconds: 300));
    final clock = Stopwatch()..start();
    Duration? first;
    var before = 0;
    await for (final now in exam.search()) {
      first ??= clock.elapsed;
      expect(now.total, 75);
      expect(now.done, inInclusiveRange(before, 75));
      before = now.done;
    }
    expect(first, lessThan(const Duration(milliseconds: 250)));
    expect(before, 75);
  });

  test('takes chat images of the chosen days, all or a random draw', () async {
    final phone = phoneWith({
      for (var id = 1; id <= 30; id++) id: FakeImage(bytes: id),
      31: FakeImage(bytes: 31, addedAt: DateTime(2026, 6, 9, 23, 59)),
      32: FakeImage(bytes: 32, addedAt: DateTime(2026, 6, 11)),
      33: FakeImage(bytes: 33, folder: 'DCIM/Camera/'),
      34: FakeImage(bytes: 34, folder: 'Pictures/Screenshots/'),
      // Moved to a new phone later. The name still says the day.
      35: FakeImage(
        bytes: 35,
        name: 'IMG-20260610-WA0001.jpg',
        addedAt: DateTime(2026, 7),
      ),
    });
    final exam = phone.engine().ownExam;
    await exam.list();
    expect(exam.count(thatDay), 31);
    final all = await exam.begin(thatDay, 100);
    expect(
      all.ids,
      unorderedEquals([for (var i = 1; i <= 30; i++) '$i', '35']),
    );
    final some = await exam.begin(thatDay, 10, random: Random(1));
    expect(some.ids, hasLength(10));
    expect(some.found, 31);
    expect(some.ids, isNot((await exam.begin(thatDay, 10)).ids));

    await exam.search().drain<void>();
    expect(phone.opened, hasLength(10));
  });

  test('the days of the choices', () {
    final [newYear, week, diwali] = ExamDays.choices(DateTime(2027, 1, 1, 9));
    expect(newYear.contains(DateTime(2026, 12, 31, 11, 59)), isFalse);
    expect(newYear.contains(DateTime(2026, 12, 31, 12)), isTrue);
    expect(week.contains(DateTime(2026, 12, 25, 23)), isFalse);
    expect(week.contains(DateTime(2026, 12, 26)), isTrue);
    expect(diwali.contains(DateTime(2026, 11, 8, 20)), isTrue);
    expect(diwali.contains(DateTime(2026, 11, 12)), isFalse);
  });

  test('decides as the app does, and the numbers add up', () async {
    final phone = everyPlace();
    final engine = phone.engine();
    await engine.scan().drain<void>();
    final inApp = <String, Finding>{
      for (final shelf in Shelf.values)
        for (final found in await engine.findings(shelf)) found.item.id: found,
    };

    final exam = await begun(phone);
    final paper = (await exam.open())!;
    for (final id in paper.ids) {
      await exam.answer(
        id,
        int.parse(id) < 10 ? ExamAnswer.forward : ExamAnswer.mine,
      );
    }
    final report = await exam.report();
    expect(report.images, hasLength(14));
    for (final image in report.images) {
      expect(image.place, ExamPlace.of(inApp[image.id]), reason: image.id);
      expect(image.reasons.isEmpty, image.place == ExamPlace.ticked);
    }
    final places = {for (final i in report.images) i.id: i.place};
    expect(places['1'], ExamPlace.ticked);
    expect(places['4'], ExamPlace.otherShelf);
    expect(places['5'], ExamPlace.keptSafe);
    expect(places['6'], ExamPlace.nowhere);
    final reasons = {for (final i in report.images) i.id: i.reasons};
    expect(reasons['3'], contains('a face or a person'));
    expect(reasons['4'], contains('words of faith'));
    expect(reasons['5'], contains('a paper'));
    expect(reasons['6'], {'no words were found on it'});
    expect(reasons['7'], {'it could not be opened'});

    // Under each heading the six places add up to its number.
    final lines = '$report'.split('\n');
    int numberIn(String line) => int.parse(line.split(': ').last);
    for (final heading in ['Forwards: 7', 'My own: 7']) {
      final at = lines.indexOf(heading);
      expect(at, isNonNegative, reason: '$report');
      final sum = lines
          .sublist(at + 1, at + 1 + ExamPlace.values.length)
          .map(numberIn)
          .reduce((a, b) => a + b);
      expect(sum, 7);
    }

    final wrong = report.disagreements;
    expect(wrong.first.answer, ExamAnswer.mine);
    expect(wrong.first.place, ExamPlace.ticked);
    expect(wrong.map((i) => i.id).toSet(), hasLength(wrong.length));
    expect(
      wrong.where((i) => i.answer == ExamAnswer.forward),
      hasLength(report.of(ExamAnswer.forward).length - 1),
    );
  });

  test('an equal file elsewhere makes it a copy, as in the app', () async {
    final phone = phoneWith({
      1: FakeImage(words: 'zorp', content: 'same', bytes: 5),
      2: FakeImage(
        words: 'zorp',
        content: 'same',
        bytes: 5,
        folder: 'Download/',
        addedAt: DateTime(2026, 5),
      ),
      3: FakeImage(bytes: 6, folder: 'Download/'),
    });
    final exam = await begun(phone);
    expect((await exam.open())!.ids, ['1']);
    await exam.answer('1', ExamAnswer.forward);
    final [image] = (await exam.report()).images;
    expect(image.place, isIn([ExamPlace.ticked, ExamPlace.onShelf]));
    expect(phone.opened, isNot(contains(3)));
  });

  test('half an exam can be finished later, and be erased', () async {
    final phone = everyPlace();
    var exam = await begun(phone);
    final ids = (await exam.open())!.ids;
    await exam.answer(ids[0], ExamAnswer.forward);
    await exam.answer(ids[1], ExamAnswer.mine);
    await exam.answer(ids[1], ExamAnswer.cantSay);

    // The lab was closed and opened again.
    phone.opened.clear();
    exam = phone.engine().ownExam;
    final paper = (await exam.open())!;
    expect(paper.ids, ids);
    expect((paper.answered, paper.next), (2, 2));
    expect(paper.answerTo(ids[1]), ExamAnswer.cantSay);
    await exam.search().drain<void>();
    // Only the one that cannot be opened is tried again.
    expect(phone.opened.toSet().difference({7, 17}), isEmpty);
    expect((await exam.report()).images, hasLength(2));

    await exam.erase();
    expect(await exam.open(), isNull);
    expect(
      phone.folder.listSync().map((f) => f.uri.pathSegments.last),
      isNot(contains(startsWith('own_exam'))),
    );
  });

  test('erasing stops a search that is going on', () async {
    final phone = everyPlace();
    final exam = phone.engine().ownExam;
    await exam.list();
    await exam.begin(thatDay, 100);
    ScanProgress? last;
    final search = exam.search().forEach((now) => last = now);
    await exam.erase();
    await search;
    expect(last!.stage, ScanStage.cancelled);
    expect(File('${phone.folder.path}/own_exam.db').existsSync(), isFalse);
  });

  test('moves nothing, and leaves the search of the app alone', () async {
    final phone = everyPlace();
    final exam = await begun(phone);
    await exam.answer('1', ExamAnswer.forward);
    await exam.report();
    expect(phone.bin.inside, isEmpty);
    expect(phone.later.states, isEmpty);
    expect(phone.behind.shown, isEmpty);
    final shelves = await phone.engine().shelves();
    expect(shelves.fold(0, (sum, s) => sum + s.count), 0);
  });

  test('an image that has left the gallery is counted as gone', () async {
    final phone = everyPlace();
    final exam = await begun(phone);
    await exam.answer('1', ExamAnswer.forward);
    await exam.answer('2', ExamAnswer.mine);
    phone.images.remove(1);
    await exam.search().drain<void>();
    final report = await exam.report();
    expect((report.gone, report.images.length), (1, 1));
    expect('$report', contains('Answered: 2, no longer on the phone: 1'));
  });

  test('the copied text holds nothing of an image', () async {
    final phone = phoneWith({
      48213: FakeImage(
        words: 'Good Morning Zebulon Quixley 77123',
        name: 'IMG-20260610-WA9876.jpg',
        folder: '${whatsapp}Zanzibar/',
        bytes: 654321,
        width: 1357,
      ),
      48214: FakeImage(words: 'Happy Birthday Quixley', bytes: 654322),
      48215: FakeImage(words: 'Good Morning. Tax Invoice 99881', bytes: 654323),
      48216: FakeImage(words: 'Radhe Radhe Good Morning', bytes: 654324),
      48217: FakeImage(words: 'Diwali 2026 zorp', bytes: 654325),
      48218: FakeImage(words: null, bytes: 654326),
      48219: FakeImage(words: 'zorp', bytes: 654327)..isFavourite = true,
    });
    final exam = await begun(phone);
    for (final (at, id) in (await exam.open())!.ids.indexed) {
      await exam.answer(id, ExamAnswer.values[at % 3]);
    }
    for (final answer in ExamAnswer.values) {
      for (final id in (await exam.open())!.ids) {
        await exam.answer(id, answer);
      }
      final text = '${await exam.report()}';
      for (final secret in <String>[
        'Zebulon', 'Quixley', '77123', 'zorp', '99881', 'Radhe', 'Invoice', //
        'IMG', 'WA9876', 'jpg', 'Zanzibar', 'WhatsApp', '65432', '1357',
        '4821', '2026', '/',
      ]) {
        expect(text.toLowerCase(), isNot(contains(secret.toLowerCase())));
      }
      // Whatever is added later: one fixed text and small numbers in each line.
      for (final line in text.split('\n')) {
        expect(_allowed.hasMatch(line), isTrue, reason: line);
      }
    }
  });
}

final RegExp _allowed = RegExp(
  '^(${<String>[r'Rules: \d+', r'Days: one day of my own choice', r'Images from chats on those days: \d+, in the exam: \d+', r'Answered: \d+(, no longer on the phone: \d+)?', r"(Forwards|My own|Can't say): \d+", r'Why forwards were not ticked \(one can have several reasons\):', for (final place in ExamPlace.values) '  ${RegExp.escape(place.label)}: \\d+', for (final reason in _reasons) '  ${RegExp.escape(reason)}: \\d+'].join('|')})\$',
);

const List<String> _reasons = <String>[
  'a face or a person',
  'a paper',
  'kept, favourite, filed or brought back by the person',
  'words of faith',
  'a message: news to somebody, a time, a price, a phone number, a notice',
  'a name on a birthday card',
  'a festival or a quote that is not clear',
  'words that the phone could not read',
  'unfamiliar words',
  'too few points without any of these',
  'everyday words that papers use',
  'it could not be opened',
  'no words were found on it',
  'no greeting, festival, birthday or quote was seen in its words',
  'its words were not read',
];
