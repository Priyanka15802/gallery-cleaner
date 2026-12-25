import 'package:engine/src/rules/load_rule_book.dart';
import 'package:engine/src/rules/normalise.dart';
import 'package:engine/src/rules/rule_book.dart';
import 'package:flutter_test/flutter_test.dart';

import 'read_rule_book.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final book = readRuleBook();

  Festival festival(String slug) =>
      book.festivals.singleWhere((f) => f.slug == slug);

  test('the book is built into the package', () async {
    final loaded = await loadRuleBook();
    expect(loaded.festivals.length, book.festivals.length);
  });

  test('every festival in PRODUCT.md has a date in each year', () {
    expect(book.festivals, hasLength(38));
    for (final festival in book.festivals) {
      for (var year = 2023; year <= 2028; year++) {
        expect(
          festival.dates.where((d) => d.start.year == year),
          isNotEmpty,
          reason: '${festival.slug} $year',
        );
      }
    }
  });

  test('a festival is near only inside its own window', () {
    final diwali = festival('diwali');
    expect(diwali.near(DateTime(2026, 10, 30)), (distance: 9, year: 2026));
    expect(diwali.near(DateTime(2026, 10, 29)), isNull);
    expect(diwali.near(DateTime(2026, 11, 9)), (distance: 0, year: 2026));
    expect(diwali.near(DateTime(2026, 11, 14, 23)), (distance: 5, year: 2026));
    expect(diwali.near(DateTime(2026, 11, 15)), isNull);
  });

  test('both Navratris begin with the lunar month', () {
    final padwa = festival('gudi-padwa').dates.map((d) => d.start).toSet();
    final navratri = festival('navratri').dates.map((d) => d.start);
    expect(navratri.toSet().containsAll(padwa), isTrue);
  });

  test('New Year belongs to the year that begins', () {
    expect(festival('new-year').near(DateTime(2026, 12, 28))?.year, 2027);
  });

  test('two spellings of one word become the same', () {
    expect(wordsIn('हिन्दी'), wordsIn('हिंदी'));
    expect(wordsIn('ज़िन्दगी'), wordsIn('जिंदगी'));
    expect(wordsIn('माँ।'), wordsIn('मां'));
    expect(wordsIn('G00D M0RNlNG'), wordsIn('good morning'));
    expect(wordsIn('G O O D'), wordsIn('good'));
    expect(wordsIn("Women’s"), wordsIn('womens'));
    expect(wordsIn('२०२६'), <String>['2026']);
  });

  test('only one clear wrong letter is put right', () {
    expect(book.read('birthdoy'), wordsIn('birthday'));
    expect(book.read('mprning'), wordsIn('morning'));
    expect(book.read('watch'), wordsIn('watch'));
    expect(book.read('zzzzzzz'), wordsIn('zzzzzzz'));
  });

  test('near copies need the same words and the same numbers', () {
    expect(saysTheSame('Meet on 12 May', 'MEET ON 12 MAY'), isTrue);
    expect(saysTheSame('Meet on 12 May', 'Meet on 13 May'), isFalse);
    expect(saysTheSame('Hello', 'Hello'), isFalse);
    expect(saysTheSame('', ''), isFalse);
  });

  test('a broken data file is noticed', () {
    expect(
      () => RuleBook.parse(
        words: 'heading,language,phrase,note\nnonsense,en,hello,',
        festivals: '',
        festivalDates: '',
      ),
      throwsFormatException,
    );
    expect(splitCsvLine('a,"b, ""c""",'), <String>['a', 'b, "c"', '']);
  });
}
