/// The last day that a poster names, or null when it names none.
///
/// A poster rarely says the year. Then it is the one that puts the day nearest
/// to when the image came, and in doubt the later one. Finding a day too many
/// only means that the image stays where it is for longer.
DateTime? lastDayNamed(String text, DateTime arrived) {
  final said = text.replaceAllMapped(
    RegExp('[०-९]'),
    (m) => String.fromCharCode(m[0]!.codeUnitAt(0) - 0x0966 + 0x30),
  );
  DateTime? last;
  void add(DateTime? day) {
    if (day != null && (last == null || day.isAfter(last!))) last = day;
  }

  for (final m in _dayAndMonth.allMatches(said)) {
    add(_day(int.parse(m[1]!), _monthOf(m[2]!), m[3], arrived));
  }
  for (final m in _monthAndDay.allMatches(said)) {
    add(_day(int.parse(m[2]!), _monthOf(m[1]!), m[3], arrived));
  }
  for (final m in _inFigures.allMatches(said)) {
    // Open "24/7".
    if (m[0] == '24/7') continue;
    add(_day(int.parse(m[1]!), int.parse(m[3] ?? m[5]!), m[4], arrived));
  }
  for (final m in _yearFirst.allMatches(said)) {
    add(_day(int.parse(m[3]!), int.parse(m[2]!), m[1], arrived));
  }
  // Those with a day are known by now.
  final others = said
      .replaceAll(_dayAndMonth, ' ')
      .replaceAll(_monthAndDay, ' ');
  for (final m in _monthAlone.allMatches(others)) {
    // "May" alone is mostly not a month: "you may apply".
    if (m[2] == null && m[1]!.toLowerCase() == 'may') continue;
    // The last day of that month.
    final first = _day(1, _monthOf(m[1]!), m[2], arrived);
    if (first != null) add(DateTime(first.year, first.month + 1, 0));
  }
  final rest = others.replaceAll(_inFigures, ' ').replaceAll(_yearFirst, ' ');
  for (final m in _year.allMatches(rest.replaceAll(_monthAlone, ' '))) {
    // "2026-27" is a school year that begins in the first one.
    final year = int.parse(m[0]!);
    if (year > arrived.year) add(DateTime(year, 12, 31));
  }
  return last;
}

/// Null when there is no such day.
DateTime? _day(int day, int? month, String? year, DateTime arrived) {
  if (month == null || month < 1 || month > 12 || day < 1 || day > 31) {
    return null;
  }
  if (year != null) {
    final n = int.parse(year);
    return DateTime(n < 100 ? 2000 + n : n, month, day);
  }
  final thisYear = DateTime(arrived.year, month, day);
  final ahead = thisYear.difference(arrived).inDays;
  if (ahead < -_longPast) return DateTime(arrived.year + 1, month, day);
  if (ahead > _nearlyAYear) return DateTime(arrived.year - 1, month, day);
  return thisYear;
}

/// A poster that comes later than this after its day is one for next year.
const int _longPast = 60;

/// "28 December" on a poster that came on 3 January was last week.
const int _nearlyAYear = 335;

const String _months =
    'jan(?:uary)?|feb(?:ruary)?|mar(?:ch)?|apr(?:il)?|may|june?|july?|'
    'aug(?:ust)?|sept?(?:ember)?|oct(?:ober)?|nov(?:ember)?|dec(?:ember)?|'
    'जनवरी|फरवरी|फ़रवरी|मार्च|अप्रैल|मई|जून|जुलाई|अगस्त|सितंबर|सितम्बर|'
    'अक्टूबर|अक्तूबर|नवंबर|नवम्बर|दिसंबर|दिसम्बर|'
    'जानेवारी|फेब्रुवारी|एप्रिल|मे|जुलै|ऑगस्ट|सप्टेंबर|ऑक्टोबर|नोव्हेंबर|डिसेंबर';

const Map<String, int> _hindiMonths = <String, int>{
  'जनवरी': 1, 'फरवरी': 2, 'फ़रवरी': 2, 'मार्च': 3, 'अप्रैल': 4, //
  'मई': 5, 'जून': 6, 'जुलाई': 7, 'अगस्त': 8, 'सितंबर': 9, 'सितम्बर': 9,
  'अक्टूबर': 10, 'अक्तूबर': 10, 'नवंबर': 11, 'नवम्बर': 11, 'दिसंबर': 12,
  'दिसम्बर': 12, 'जानेवारी': 1, 'फेब्रुवारी': 2, 'एप्रिल': 4, 'मे': 5,
  'जुलै': 7, 'ऑगस्ट': 8, 'सप्टेंबर': 9, 'ऑक्टोबर': 10, 'नोव्हेंबर': 11,
  'डिसेंबर': 12,
};

int? _monthOf(String name) {
  final hindi = _hindiMonths[name];
  if (hindi != null) return hindi;
  const names = 'janfebmaraprmayjunjulaugsepoctnovdec';
  final at = names.indexOf(name.toLowerCase().substring(0, 3));
  return at < 0 ? null : at ~/ 3 + 1;
}

const String _noLetter = '(?![A-Za-z\u0900-\u097F])';

/// "14 March", "2nd of Oct 2026", "5 May '27", "25 मई". Group 3 is the year.
final RegExp _dayAndMonth = RegExp(
  '(?<![0-9:.])([0-3]?[0-9]) *(?:st|nd|rd|th)?(?: of)?[ .,/-]*($_months)$_noLetter'
  "(?:[ ,./'’-]*(20[0-9]{2}|(?<=['’/-])[0-9]{2})(?![0-9:.]))?",
  caseSensitive: false,
);

/// "March 14", "Oct 2nd, 2026".
final RegExp _monthAndDay = RegExp(
  '(?<![A-Za-z\u0900-\u097F])($_months)$_noLetter[ .,-]*([0-3]?[0-9])(?:st|nd|rd|th)?'
  '(?![0-9:])(?! *(?:[ap]\\.?m|बजे|baje|to\\b|-))(?:[ ,-]*(20[0-9]{2}))?',
  caseSensitive: false,
);

/// "12/06/26", "12-6-2026", "12/6".
final RegExp _inFigures = RegExp(
  '(?<![0-9/.:-])([0-3]?[0-9])(?:([/.-])([01]?[0-9])\\2(20[0-9]{2}|[0-9]{2})|'
  '/([01]?[0-9]))(?![0-9/])',
);

final RegExp _yearFirst = RegExp(
  '(?<![0-9])(20[0-9]{2})[/.-]([01]?[0-9])[/.-]([0-3]?[0-9])(?![0-9])',
);

/// "April 2027", "starting in June".
final RegExp _monthAlone = RegExp(
  '(?<![A-Za-z\u0900-\u097F])($_months)$_noLetter(?: *,? *(20[0-9]{2}))?',
  caseSensitive: false,
);

final RegExp _year = RegExp(r'(?<![0-9])20[0-9]{2}(?![0-9])');
