import 'normalise.dart';

/// The headings of `assets/rules/words.csv`.
///
/// Those ending in `Maybe` are everyday words. One alone only adds doubt.
enum Heading {
  goodMorning,
  goodNight,
  wish,
  birthday,
  quote,
  quoteWord,

  /// Someone whose sayings are passed on. The name alone is not a quote.
  quoteAuthor,

  /// Turns of phrase and proverbs that hardly anything but a saying has: "the
  /// one who", "actions speak louder". Like the next two they find the shelf
  /// of a card that says nothing else. Since C38 such a card is ticked when it
  /// came through a chat and every word is one we know (`isPlainSaying`).
  saying,

  /// What sayings are full of, but other texts have too: "river", "becomes",
  /// "never". It takes several.
  sayingHint,

  /// One of these and it is no saying: "shop", "please", "sorry", "recipe".
  noSaying,
  devotional,

  /// "God" in any language. Part of many ordinary wishes.
  god,

  /// "Jai", "Lord", "Devi": the word after it is usually a holy name.
  faithTitle,

  /// Named days that have no shelf of their own.
  otherDay,
  document,
  documentMaybe,
  bill,
  billMaybe,
  ticket,
  ticketMaybe,
  medical,
  medicalMaybe,

  /// Everyday words that papers use beside figures, such as "advance" or
  /// "slip". They count only where nothing greets, wishes or quotes.
  paperWord,

  /// Written for the people who received it: invitations, school and office
  /// notices, offers.
  notice,
  noticeMaybe,

  /// About someone who died.
  memorial,

  /// Ordinary words of greeting cards. Anything else on a birthday card is
  /// probably a name, and a greeting full of other words is probably news.
  common,

  /// Known words that are also a first name or a relative, such as "Khushi" or
  /// "Didi". On a birthday card they name someone.
  name,

  /// Ordinary words that nobody is called, such as "candles" or "storm". They
  /// count on birthday cards only, where any other word may be a name. They are
  /// not [common], because personal messages are full of them too.
  noName,

  /// "Dadi", "our first", "married": the card is about someone in the family.
  family,

  /// "I made", "was", "with the": words of a caption. Ordinary on a card with a
  /// wish. Beside a festival's name alone they say that it is someone's own.
  ownStory,

  /// "May this", "have a blessed", "आपके जीवन में": a wish without the word.
  blessing,

  /// Small words around the name of a festival: "the", "of India".
  title,

  /// Words of jokes. A joke about New Year is not a wish. "Husband" and "wife"
  /// are here too: such a card is a joke or the couple's own.
  joke,

  /// Somebody tells, asks or wants something: "last night", "call me",
  /// "le aana". Beside a greeting one is enough to make it a message to one
  /// person.
  message,

  /// Words of such messages that cards use too. It takes two different ones.
  messageMaybe,

  /// Who a message tells about, "I" or "your father", and what they did or how
  /// they are, "reached" or "unwell". One after the other they are a message.
  teller,
  deed,

  /// What may stand between the two: "has just".
  helper,

  /// Whom a message is for: "beta", "sir". Cards say "friends".
  addressee,

  /// What only an app, a game or a news page writes: "high score", "read more".
  /// For screenshots only, like the next two.
  screenshotApp,

  /// Everyday words that such pages are full of: "video", "rain".
  screenshotTopic,

  /// One of these is enough for a screenshot not to be offered: "seat", "OTP",
  /// "last seen", "near".
  screenshotMatters;

  static Heading? _named(String csvName) {
    final wanted = csvName.replaceAll('_', '').toLowerCase();
    for (final heading in values) {
      if (heading.name.toLowerCase() == wanted) return heading;
    }
    return null;
  }
}

final class Festival {
  const Festival({
    required this.slug,
    required this.daysBefore,
    required this.daysAfter,
    required this.dates,
  });

  final String slug;

  /// Cards arrive this many days before the first day and after the last.
  final int daysBefore;
  final int daysAfter;
  final List<({DateTime start, DateTime end})> dates;

  /// How far [day] is from the festival and that festival's year, or null when
  /// no date is near.
  ({int distance, int year})? near(DateTime day) {
    final at = DateTime.utc(day.year, day.month, day.day);
    ({int distance, int year})? best;
    for (final (:start, :end) in dates) {
      final before = start.difference(at).inDays;
      final after = at.difference(end).inDays;
      if (before > daysBefore || after > daysAfter) continue;
      final distance = before > 0 ? before : (after > 0 ? after : 0);
      if (best == null || distance < best.distance) {
        best = (distance: distance, year: start.year);
      }
    }
    return best;
  }
}

/// A phrase that means a festival only on the days around it.
final class FestivalHint {
  const FestivalHint(this.festival, {required this.isSaying, this.year});

  final Festival festival;

  /// A card may say this and nothing else.
  final bool isSaying;

  /// The only year of the festival that is meant: "2027" is not New Year 2026.
  final int? year;
}

/// What a phrase stands for.
final class Meaning {
  Meaning._();

  final Set<Heading> headings = <Heading>{};
  final List<Festival> festivals = <Festival>[];

  /// Festivals that this phrase only hints at. It counts near the festival,
  /// and next to a wish unless it is a saying such as "Jai Hind".
  final List<FestivalHint> hints = <FestivalHint>[];

  /// Hindi in English letters.
  bool isHinglish = false;

  /// Marathi, and not a word that Hindi has too.
  bool isMarathi = false;
}

final class Match {
  const Match(this.start, this.end, this.meaning);

  final int start;
  final int end;
  final Meaning meaning;
}

/// The word lists and festival dates, ready for looking things up.
final class RuleBook {
  RuleBook._();

  factory RuleBook.parse({
    required String words,
    required String festivals,
    required String festivalDates,
  }) {
    final book = RuleBook._();
    for (final row in _rows(words)) {
      final heading = Heading._named(row['heading']!);
      if (heading == null) {
        throw FormatException('Unknown heading in words.csv: $row');
      }
      final list = _safety.contains(heading)
          ? book._safetyWords
          : _message.contains(heading)
          ? book._messageWords
          : _screenshot.contains(heading)
          ? book._screenshotWords
          : _sayings.contains(heading)
          ? book._sayingWords
          : heading == Heading.noName
          ? book._noNames
          : book._words;
      final meaning = list.meaningOf(row['phrase']!)..headings.add(heading);
      if (row['language'] == 'hinglish') meaning.isHinglish = true;
      if (row['language'] == 'mr') meaning.isMarathi = true;
    }
    final dates = <String, List<({DateTime start, DateTime end})>>{};
    for (final row in _rows(festivalDates)) {
      dates.putIfAbsent(row['festival']!, () => []).add((
        start: DateTime.parse('${row['start']}T00:00:00Z'),
        end: DateTime.parse('${row['end']}T00:00:00Z'),
      ));
    }
    for (final row in _rows(festivals)) {
      final slug = row['festival']!;
      final festival = Festival(
        slug: slug,
        daysBefore: int.parse(row['days_before']!),
        daysAfter: int.parse(row['days_after']!),
        dates: dates[slug] ?? (throw FormatException('No dates for $slug')),
      );
      book.festivals.add(festival);
      for (final phrase in row['words']!.split('|')) {
        // "Merry Christmas" is a wish as well as a name.
        final isWish = wordsIn(phrase).any(book._isWish);
        book._addFestival(phrase, festival, isWish: isWish);
        if (!isWish) book._addFestival('happy $phrase', festival, isWish: true);
      }
      for (final phrase in row['sayings']!.split('|')) {
        book._addHint(phrase, festival, isSaying: true);
      }
      for (final phrase in row['hints']!.split('|')) {
        book._addHint(phrase, festival, isSaying: false);
      }
    }
    return book;
  }

  /// These are looked for on their own, so that no greeting can hide them.
  static const Set<Heading> _safety = <Heading>{
    Heading.document,
    Heading.documentMaybe,
    Heading.bill,
    Heading.billMaybe,
    Heading.ticket,
    Heading.ticketMaybe,
    Heading.medical,
    Heading.medicalMaybe,
    Heading.paperWord,
    Heading.notice,
    Heading.noticeMaybe,
    Heading.memorial,
  };

  /// On their own as well. They never hide a paper or a greeting.
  static const Set<Heading> _message = <Heading>{
    Heading.message,
    Heading.messageMaybe,
    Heading.teller,
    Heading.deed,
    Heading.helper,
    Heading.addressee,
  };

  /// On their own as well, and never used to put a misread word right. So they
  /// change nothing for any other image.
  static const Set<Heading> _screenshot = <Heading>{
    Heading.screenshotApp,
    Heading.screenshotTopic,
    Heading.screenshotMatters,
  };

  /// On their own too, and never used to put a misread word right.
  static const Set<Heading> _sayings = <Heading>{
    Heading.saying,
    Heading.sayingHint,
    Heading.noSaying,
  };

  final List<Festival> festivals = <Festival>[];
  final _PhraseList _words = _PhraseList();
  final _PhraseList _safetyWords = _PhraseList();
  final _PhraseList _messageWords = _PhraseList();
  final _PhraseList _screenshotWords = _PhraseList();
  final _PhraseList _sayingWords = _PhraseList();
  final _PhraseList _noNames = _PhraseList();
  final Map<String, String> _repaired = <String, String>{};

  bool _isWish(String word) => _words
      .find(<String>[word])
      .any((m) => m.meaning.headings.contains(Heading.wish));

  void _addFestival(String phrase, Festival festival, {required bool isWish}) {
    final meaning = _words.meaningOf(phrase);
    if (isWish) meaning.headings.add(Heading.wish);
    if (!meaning.festivals.contains(festival)) meaning.festivals.add(festival);
  }

  /// "{year}" in a phrase stands for the year of the festival, and "{last}" for
  /// the one before it.
  void _addHint(String phrase, Festival festival, {required bool isSaying}) {
    if (phrase.isEmpty) return;
    final years = phrase.contains('{')
        ? festival.dates.map((d) => d.start.year).toSet()
        : <int?>{null};
    for (final year in years) {
      final written = year == null
          ? phrase
          : phrase
                .replaceAll('{year}', '$year')
                .replaceAll('{last}', '${year - 1}');
      _words
          .meaningOf(written)
          .hints
          .add(FestivalHint(festival, isSaying: isSaying, year: year));
    }
  }

  /// Image text as words, with single wrong letters put right.
  List<String> read(String text) => <String>[
    for (final word in wordsIn(text)) _repair(word),
  ];

  /// Greetings, festivals, faith, quotes and ordinary words.
  List<Match> find(List<String> words) => _words.find(words);

  /// Documents, bills, tickets, medical papers, notices and memorials.
  List<Match> findSafety(List<String> words) => _safetyWords.find(words);

  /// Words with which somebody tells or asks this person something.
  List<Match> findMessage(List<String> words) => _messageWords.find(words);

  /// Ordinary words that are no names.
  List<Match> findNoNames(List<String> words) => _noNames.find(words);

  /// What tells a saying from other texts.
  List<Match> findSaying(List<String> words) => _sayingWords.find(words);

  /// What a screenshot shows, in words as [wordsIn] gives them.
  List<Match> findOnScreenshot(List<String> words) =>
      _screenshotWords.find(words);

  bool _knows(String word) =>
      _words.knows(word) ||
      _safetyWords.knows(word) ||
      _messageWords.knows(word);

  /// How many looked-up words to remember before starting again.
  static const int _repairedLimit = 5000;

  /// In shorter words one letter often makes another real word, such as
  /// "match" and "watch".
  static const int _repairFrom = 6;

  String _repair(String word) {
    if (word.length < _repairFrom || isNumber(word) || _knows(word)) {
      return word;
    }
    final known = _repaired[word];
    if (known != null) return known;
    if (_repaired.length >= _repairedLimit) _repaired.clear();
    return _repaired[word] = _findRepair(word) ?? word;
  }

  String? _findRepair(String word) {
    // "morninggg", or a letter read twice.
    final single = word.replaceAllMapped(_double, (m) => m[1]!);
    if (_knows(single)) return single;
    // A wrong letter is more common than a missing or an extra one.
    return _onlyNeighbour(word, <int>[word.length]) ??
        _onlyNeighbour(word, <int>[word.length - 1, word.length + 1]);
  }

  /// The known word one letter away. Null when there is none, or two.
  String? _onlyNeighbour(String word, List<int> lengths) {
    String? found;
    for (final length in lengths) {
      for (final list in <_PhraseList>[_safetyWords, _words]) {
        for (final candidate in list.ofLength(length)) {
          if (candidate == found || !_oneLetterApart(word, candidate)) continue;
          if (found != null) return null;
          found = candidate;
        }
      }
    }
    return found;
  }

  static final RegExp _double = RegExp(r'(.)\1');

  static bool _oneLetterApart(String a, String b) {
    final short = a.length <= b.length ? a : b;
    final long = a.length <= b.length ? b : a;
    var i = 0;
    while (i < short.length && short.codeUnitAt(i) == long.codeUnitAt(i)) {
      i++;
    }
    return short.length == long.length
        ? short.substring(i + 1) == long.substring(i + 1)
        : short.substring(i) == long.substring(i + 1);
  }

  static Iterable<Map<String, String>> _rows(String csv) sync* {
    List<String>? titles;
    for (final line in csv.split('\n')) {
      if (line.trim().isEmpty) continue;
      final cells = splitCsvLine(line);
      if (titles == null) {
        titles = cells;
        continue;
      }
      if (cells.length != titles.length) {
        throw FormatException('Wrong number of columns: $line');
      }
      yield <String, String>{
        for (final (i, title) in titles.indexed) title: cells[i],
      };
    }
  }
}

/// One line of a CSV file. Cells may be in double quotes, but may not hold a
/// line break.
List<String> splitCsvLine(String line) {
  final cells = <String>[];
  final cell = StringBuffer();
  var quoted = false;
  for (var i = 0; i < line.length; i++) {
    final char = line[i];
    if (char == '"') {
      if (quoted && i + 1 < line.length && line[i + 1] == '"') {
        cell.write('"');
        i++;
      } else {
        quoted = !quoted;
      }
    } else if (char == ',' && !quoted) {
      cells.add(cell.toString());
      cell.clear();
    } else if (char != '\r') {
      cell.write(char);
    }
  }
  return cells..add(cell.toString());
}

final class _Phrase {
  _Phrase(this.words);

  final List<String> words;
  final Meaning meaning = Meaning._();

  bool startsAt(List<String> text, int at) {
    if (at + words.length > text.length) return false;
    for (var i = 0; i < words.length; i++) {
      if (text[at + i] != words[i]) return false;
    }
    return true;
  }
}

final class _PhraseList {
  /// By first word, longest phrase first.
  final Map<String, List<_Phrase>> _byFirst = <String, List<_Phrase>>{};

  /// Phrases whose spaces were lost: "goodmorning".
  final Map<String, _Phrase> _joined = <String, _Phrase>{};
  final Map<int, Set<String>> _byLength = <int, Set<String>>{};

  Meaning meaningOf(String phrase) {
    final words = wordsIn(phrase);
    if (words.isEmpty) throw FormatException('Not a phrase: "$phrase"');
    final list = _byFirst.putIfAbsent(words.first, () => <_Phrase>[]);
    for (final known in list) {
      if (known.words.length == words.length && known.startsAt(words, 0)) {
        return known.meaning;
      }
    }
    final added = _Phrase(words);
    list
      ..add(added)
      ..sort((a, b) => b.words.length.compareTo(a.words.length));
    words.forEach(_remember);
    final joined = words.join();
    if (words.length > 1 && joined.length >= 7) {
      _joined[joined] = added;
      _remember(joined);
    }
    return added.meaning;
  }

  void _remember(String word) =>
      _byLength.putIfAbsent(word.length, () => <String>{}).add(word);

  bool knows(String word) => _byLength[word.length]?.contains(word) ?? false;

  Iterable<String> ofLength(int length) =>
      _byLength[length] ?? const <String>{};

  /// From left to right, the longest phrase at each place.
  List<Match> find(List<String> text) {
    final result = <Match>[];
    var at = 0;
    while (at < text.length) {
      _Phrase? found;
      var length = 1;
      for (final phrase in _byFirst[text[at]] ?? const <_Phrase>[]) {
        if (phrase.startsAt(text, at)) {
          found = phrase;
          length = phrase.words.length;
          break;
        }
      }
      found ??= _joined[text[at]];
      if (found != null) result.add(Match(at, at + length, found.meaning));
      at += length;
    }
    return result;
  }
}
