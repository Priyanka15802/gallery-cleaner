import 'dart:math' as math;

import 'package:contracts/contracts.dart';

import '../posters/poster_rules.dart';
import '../posters/poster_words.dart';
import '../rules/decision_rules.dart';
import '../rules/normalise.dart';
import '../rules/rule_book.dart';
import 'news_words.dart';

/// Says which images from chats are news, tips and messages (C51): cuttings
/// from newspapers, tips for health and home, "share this with everyone", and
/// jokes with much writing. They have a place of their own, where nothing is
/// ever ticked in advance.
///
/// It is not enough that nothing speaks against it. The words have to be many,
/// and to say several different things that such messages say. Whatever names
/// this person or their family, or was made for them, stays where
/// `DecisionRules` put it, and so does everything in doubt. A poster stands
/// among the posters, and an image of faith on Devotional.
final class NewsRules {
  NewsRules(this.rules) : _posters = PosterRules(rules);

  final DecisionRules rules;
  final PosterRules _posters;

  /// The first day on which [facts] may stand among the news: 30 days after it
  /// came. Null when it is none, or when that is not sure. [finding] is what
  /// [rules] say about it.
  DateTime? standsFrom(ImageFacts facts, Finding? finding) {
    if (!(facts.safety?.lookedTwice ?? false) || !_isNews(facts, finding)) {
      return null;
    }
    // An image stands in one place only.
    if (_posters.standsFrom(facts, finding) != null) return null;
    return facts.item.addedAt.add(const Duration(days: _daysToWait));
  }

  static const int _daysToWait = 30;

  /// Whether only the careful look for people is still missing.
  bool needsLook(ImageFacts facts, Finding? finding) =>
      facts.safety?.lookedTwice == false && _isNews(facts, finding);

  /// Whether these first words of an image may be those of news or a tip. Then
  /// the rest has to be read before anybody can say that it is a paper. On
  /// what looks like a page they have to say so already, as a newspaper's name
  /// does, because the rest of a letter is better left unread.
  bool mayBecomeNews(ImageFacts facts, Finding? finding) {
    final text = facts.text ?? '';
    return _mayLeave(facts, finding) &&
        !_isForSomeone(text) &&
        (!facts.safety!.look.isPage ||
            _naming.findIn(wordsIn(text)).isNotEmpty);
  }

  bool _isNews(ImageFacts facts, Finding? finding) {
    if (!_mayLeave(facts, finding)) return false;
    final text = facts.text!;
    final safety = facts.safety!;
    return !_isForSomeone(text) &&
        !_isEvent(text) &&
        _saysWhatNewsSays(text, surer: safety.hasPeople || safety.look.isPage);
  }

  /// Whether [rules] have nothing to say about it that news may not take away:
  /// it is on no shelf, on Take a look, or kept safe for its words alone.
  bool _mayLeave(ImageFacts facts, Finding? finding) {
    final safety = facts.safety;
    if (safety == null ||
        facts.text == null ||
        !DecisionRules.isFromChat(facts.item.source) ||
        safety.hasCameraDetails != false ||
        safety.look.flatShare < _drawn ||
        safety.hasUnreadWords ||
        safety.seesUnreadWriting ||
        safety.hasPeople && !safety.facesCouldBeOnCard ||
        facts.looksKept ||
        facts.wasBroughtBack) {
      return false;
    }
    if (finding == null) return true;
    // A greeting, a wish or an image of faith has a shelf of its own.
    if (finding.reasons.any(_isForward.contains)) return false;
    return switch (finding.shelf) {
      Shelf.notSure => true,
      Shelf.protected => finding.guards.every(_mayBeInNews.contains),
      _ => false,
    };
  }

  /// A small face on a cutting is mostly that of somebody in the news.
  static const Set<Guard> _mayBeInNews = <Guard>{
    ...DecisionRules.papers,
    Guard.faceInPhoto,
  };

  static const Set<Reason> _isForward = <Reason>{
    Reason.greetingText,
    Reason.festivalText,
    Reason.birthdayText,
    Reason.devotionalText,
  };

  /// A cutting often has a photo in one part. A photo of a page on a table has
  /// not even this much.
  static const double _drawn = 0.5;

  /// Much writing, and at least three different signs of news, a tip, a message
  /// to pass on or a joke, one of which says what it is. Four when a person is on it, or when it looks like a
  /// page, because letters and bills look like pages too.
  bool _saysWhatNewsSays(String text, {required bool surer}) {
    final words = wordsIn(text);
    if (words.length < _fewestWords || words.length > _mostWords) return false;
    return _naming.findIn(words).isNotEmpty &&
        _signs(words).length >= (surer ? 4 : 3);
  }

  static Set<String> _signs(List<String> words) => <String>{
    ..._news.findIn(words),
    ..._tips.findIn(words),
    ..._share.findIn(words),
    ..._jokes.findIn(words),
  };

  static const int _fewestWords = 15;

  /// More is a page of a book or a long letter.
  static const int _mostWords = 220;

  /// A camp on a day, a class at an hour: that is a poster, or nothing. It
  /// stays out here even when the rule for posters does not take it.
  static bool _isEvent(String text) =>
      _eventTopics.findIn(wordsIn(text)).isNotEmpty &&
      _dayOrHour.hasMatch(text);

  static final RegExp _dayOrHour = RegExp(
    '$_d *(?:am|pm|बजे|baje)\\b|$_d *(?:st|nd|rd|th)? *(?:jan|feb|mar|apr|may|'
    'jun|jul|aug|sep|oct|nov|dec|जन|फर|मार्च|अप्रै|मई|जून|जुल|अग|सित|अक्|नव|दिस)',
    caseSensitive: false,
  );

  bool _isForSomeone(String text) {
    final words = wordsIn(text);
    if (_never.findIn(words).isNotEmpty ||
        _forOne.any((pattern) => pattern.hasMatch(text)) ||
        _hasLongNumber(text) ||
        rules.speaksOfFaith(text)) {
      return true;
    }
    final book = rules.book;
    final read = book.read(text);
    for (final match in book.findSafety(read)) {
      if (match.meaning.headings.any(_papers.contains) &&
          !_alsoInNews.has(read.sublist(match.start, match.end))) {
        return true;
      }
    }
    return book
        .find(read)
        .any((match) => match.meaning.headings.any(_faith.contains));
  }

  /// What stands against it, for the tests and the lab app.
  String explain(ImageFacts facts, Finding? finding) {
    final text = facts.text;
    final safety = facts.safety;
    if (text == null || safety == null) return 'its words are not known';
    final words = wordsIn(text);
    final read = rules.book.read(text);
    return <String>[
      if (!_mayLeave(facts, finding))
        'stays ${finding?.shelf.name} ${finding?.reasons.map((r) => r.name)}'
            ' ${finding?.guards.map((g) => g.name)}'
            '${safety.hasUnreadWords ? ' unread' : ''}'
            '${safety.look.isPage ? ' page' : ''}'
            ' faces ${safety.faces.length}'
            ' flat ${safety.look.flatShare.toStringAsFixed(2)}',
      if (!_saysWhatNewsSays(
        text,
        surer: safety.hasPeople || safety.look.isPage,
      ))
        '${words.length} words, signs ${_signs(words)}, '
            'named ${_naming.findIn(words)}',
      if (_never.findIn(words) case final never when never.isNotEmpty)
        'never $never',
      if (_forOne.any((p) => p.hasMatch(text)) || _hasLongNumber(text))
        'number or name',
      for (final m in rules.book.findSafety(read))
        if (m.meaning.headings.any(_papers.contains) &&
            !_alsoInNews.has(read.sublist(m.start, m.end)))
          'paper ${read.sublist(m.start, m.end)}',
      for (final m in rules.book.find(read))
        if (m.meaning.headings.any(_faith.contains))
          'faith or wish ${read.sublist(m.start, m.end)}',
      if (rules.speaksOfFaith(text)) 'speaks of faith',
      if (_posters.standsFrom(facts, finding) != null) 'a poster',
      if (_isEvent(text)) 'an event',
    ].join('; ');
  }

  static const Set<Heading> _papers = <Heading>{
    Heading.document,
    Heading.bill,
    Heading.ticket,
    Heading.medical,
    Heading.memorial,
  };

  /// What is about faith stays on Devotional, and a birthday on its shelf.
  /// Wishes are known from the finding's reasons. These words look too much
  /// like others ("washing", "sleep well") to keep anything out on their own.
  static const Set<Heading> _faith = <Heading>{
    Heading.birthday,
    Heading.devotional,
    Heading.god,
    Heading.faithTitle,
  };

  static const String _d = '[0-9०-९]';

  /// An order, an account, an application. A phone number, a price and a
  /// helpline are not.
  /// "20 20 20" is a rule for the eyes, not an account.
  static bool _hasLongNumber(String text) =>
      _number.allMatches(text.replaceAll(_phone, ' ')).any((m) {
        final number = m[0]!;
        return number.replaceAll(_noDigit, '').length >= 6 &&
            _threeDigits.hasMatch(number);
      });

  static final RegExp _threeDigits = RegExp('$_d{3}');

  static final RegExp _phone = RegExp(
    '(?<!$_d)(?:\\+?91[ -]?|0)?[6-9६-९]$_d{4}[ -]?$_d{5}(?!$_d)|'
    '(?<!$_d)1800[ -]?$_d{3}[ -]?$_d{3,4}',
  );
  static final RegExp _number = RegExp('$_d(?:[ ,.-]?$_d)*');
  static final RegExp _noDigit = RegExp('[^0-9०-९]');

  static final List<RegExp> _forOne = <RegExp>[
    // "Name: Ananya", "नाम: अमन".
    RegExp(r'(?:^|\s)(?:name|naam|नाम)\s*:', caseSensitive: false),
    // "Patient: Rohan, 8 years", "मरीज: रवि, 45 वर्ष".
    RegExp(
      '(?:patient|मरीज|रोगी)[^\\n]{0,40}$_d{1,3} *(?:years|yrs|वर्ष|साल)',
      caseSensitive: false,
    ),
    // A dose, or a reading of the blood.
    RegExp('$_d *(?:mg|ml|मिग्रा|g/dl|mg/dl)\\b', caseSensitive: false),
    // "GV8841", "B-304", "Flat 402", "Class 4 B".
    RegExp(r'\b[A-Z]{2,5}[0-9]{4,}\b|\b[A-Z]-[0-9]{2,4}\b'),
    RegExp(
      r'\b(?:flat|house|plot|room|class) *(?:no\.? *)?[0-9]{1,4} *[A-Z]?\b',
      caseSensitive: false,
    ),
    // "The Sharma family", "वर्मा परिवार" as the last line.
    RegExp(r'(?:^|\n)\s*(?:[Tt]he\s+)?[A-Z][a-z]+\s+[Ff]amily\s*$'),
    RegExp(r'(?:^|\n)\s*\S+\s+परिवार\s*$'),
    // "Beta, ..." at the start, "Love, Mummy" or "मम्मी" below.
    RegExp(r'^\s*(?:beta|बेटा|beta ji)\s*,', caseSensitive: false),
    RegExp(
      r'(?:^|\n)\s*(?:love,?\s*)?(?:mummy|mom|papa|dad|मम्मी|पापा|मां|माँ)\s*$',
      caseSensitive: false,
    ),
    // "Love, Mummy", "Meena and Rakesh" below a letter.
    RegExp(r'(?:^|\n)\s*[A-Z][a-z]+ and [A-Z][a-z]+\s*$'),
  ];

  static final _Phrases _eventTopics = _Phrases(posterTopics);
  static final _Phrases _naming = _Phrases(namingSigns);
  static final _Phrases _news = _Phrases(newsSigns);
  static final _Phrases _tips = _Phrases(tipSigns);
  static final _Phrases _share = _Phrases(shareSigns);
  static final _Phrases _jokes = _Phrases(jokeSigns);
  static final _Phrases _never = _Phrases(neverInNews);
  static final _Phrases _alsoInNews = _Phrases(alsoInNews);
}

final class _Phrases {
  _Phrases(String list) {
    for (final phrase in list.split('|')) {
      final words = wordsIn(phrase);
      if (words.isEmpty) continue;
      _all.add(words.join(' '));
      _longest = math.max(_longest, words.length);
    }
  }

  final Set<String> _all = <String>{};
  int _longest = 1;

  bool has(List<String> words) => _all.contains(words.join(' '));

  /// From left to right, the longest one at each place.
  Set<String> findIn(List<String> words) {
    final found = <String>{};
    for (var at = 0; at < words.length;) {
      var length = math.min(_longest, words.length - at);
      while (length > 0 && !has(words.sublist(at, at + length))) {
        length--;
      }
      if (length > 0) found.add(words.sublist(at, at + length).join(' '));
      at += math.max(1, length);
    }
    return found;
  }
}
