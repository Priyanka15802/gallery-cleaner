import 'dart:math' as math;

import 'package:contracts/contracts.dart';

import '../rules/decision_rules.dart';
import '../rules/normalise.dart';
import '../rules/rule_book.dart';
import 'poster_date.dart';
import 'poster_words.dart';

/// Says which images from chats are posters and announcements: a class, a sale,
/// a meeting, a job. They have a place of their own, where nothing is ever
/// ticked in advance.
///
/// It is not enough that nothing speaks against it. The words have to name
/// something that posters are about, and to speak to everybody. In doubt the
/// image stays where `DecisionRules` put it.
final class PosterRules {
  const PosterRules(this.rules);

  final DecisionRules rules;

  /// The first day on which [facts] may stand among the posters. Null when it is
  /// no poster, or when that is not sure. [finding] is what [rules] say about it.
  DateTime? standsFrom(ImageFacts facts, Finding? finding) =>
      (facts.safety?.lookedTwice ?? false) ? _from(facts, finding) : null;

  /// Whether only the careful look for people is still missing.
  bool needsLook(ImageFacts facts, Finding? finding) =>
      facts.safety?.lookedTwice == false && _from(facts, finding) != null;

  /// Whether these first words of an image may be those of a poster. Then the
  /// rest has to be read before anybody can say that it is a paper.
  bool mayBecomePoster(ImageFacts facts, Finding? finding) =>
      _mayLeave(facts, finding) && !_isForSomeone(facts.text ?? '');

  DateTime? _from(ImageFacts facts, Finding? finding) {
    if (!_mayLeave(facts, finding)) return null;
    final text = facts.text!;
    if (!_speaksToEverybody(text, showsPeople: facts.safety!.hasPeople) ||
        _isForSomeone(text)) {
      return null;
    }
    final arrived = facts.item.addedAt;
    final month = arrived.add(const Duration(days: _daysToWait));
    final last = lastDayNamed(text, arrived);
    if (last == null) return month;
    final after = DateTime(last.year, last.month, last.day + 1);
    return after.isAfter(month) ? after : month;
  }

  static const int _daysToWait = 30;

  /// Whether [rules] have nothing to say about it that a poster may not take
  /// away: it is on no shelf, on Take a look, or it is kept safe for its words
  /// alone.
  bool _mayLeave(ImageFacts facts, Finding? finding) {
    final safety = facts.safety;
    if (safety == null ||
        facts.text == null ||
        !_fromChat.contains(facts.item.source) ||
        safety.hasCameraDetails != false ||
        safety.look.flatShare < _drawn ||
        safety.look.isPage ||
        safety.hasUnreadWords ||
        safety.hasPeople && !safety.facesCouldBeOnCard ||
        facts.looksKept) {
      return false;
    }
    if (finding == null) return true;
    // A greeting, a saying or an image of faith is no poster. "Diwali sale" is.
    if (finding.reasons.any(_isForward.contains)) return false;
    return switch (finding.shelf) {
      Shelf.notSure => true,
      Shelf.protected => finding.guards.every(_mayBeOnPosters.contains),
      _ => false,
    };
  }

  /// A small face on a poster is mostly that of a model or a teacher. The words
  /// have to be surer then.
  static const Set<Guard> _mayBeOnPosters = <Guard>{
    ...DecisionRules.papers,
    Guard.faceInPhoto,
  };

  static const Set<MediaSource> _fromChat = <MediaSource>{
    MediaSource.whatsapp,
    MediaSource.whatsappBusiness,
    MediaSource.telegram,
  };

  static const Set<Reason> _isForward = <Reason>{
    Reason.greetingText,
    Reason.birthdayText,
    Reason.quoteText,
    Reason.devotionalText,
  };

  /// Posters often have a photo in one half. A photo of one on a wall has not
  /// even this much.
  static const double _drawn = 0.5;

  bool _speaksToEverybody(String text, {required bool showsPeople}) {
    final words = wordsIn(text);
    if (words.length < _fewestWords || words.length > _mostWords) return false;
    final topics = _topics.findIn(words);
    final calls = _calls.findIn(words);
    // Two things that posters are about and a day or an hour say as much as
    // "all are welcome": "Blood donation camp, 14 June".
    final isEvent = topics.length >= 2 && _dayOrHour.hasMatch(text);
    if (topics.isEmpty || calls.isEmpty && !isEvent && !_phone.hasMatch(text)) {
      return false;
    }
    final signs = <String>{
      ...topics,
      ...calls,
      if (_phone.hasMatch(text)) 'phone',
      if (_percent.hasMatch(text)) 'percent',
      if (isEvent) 'event',
    };
    return signs.length >= (showsPeople ? 3 : 2);
  }

  static const int _fewestWords = 4;

  /// More is a letter or an article.
  static const int _mostWords = 90;

  bool _isForSomeone(String text) {
    final words = wordsIn(text);
    if (_never.findIn(words).isNotEmpty ||
        _codes.any((code) => code.hasMatch(text)) ||
        _hasLongNumber(text) ||
        rules.speaksOfFaith(text)) {
      return true;
    }
    final book = rules.book;
    final read = book.read(text);
    for (final match in book.findSafety(read)) {
      if (match.meaning.headings.any(_papers.contains) &&
          !_alsoOnPosters.has(read.sublist(match.start, match.end))) {
        return true;
      }
    }
    return book
        .find(read)
        .any(
          (match) =>
              match.meaning.headings.any(_greets.contains) &&
              !_alsoOnPosters.has(read.sublist(match.start, match.end)),
        );
  }

  /// What stands against it, for the tests and the lab app.
  String explain(ImageFacts facts, Finding? finding) {
    final text = facts.text;
    if (text == null || facts.safety == null) return 'its words are not known';
    final words = wordsIn(text);
    final read = rules.book.read(text);
    return <String>[
      if (!_mayLeave(facts, finding))
        'stays ${finding?.shelf.name} ${finding?.reasons.map((r) => r.name)}'
            '${facts.safety!.hasUnreadWords ? ' unread' : ''}'
            '${facts.safety!.look.isPage ? ' page' : ''}'
            ' faces ${facts.safety!.faces.length}'
            ' flat ${facts.safety!.look.flatShare.toStringAsFixed(2)}',
      if (!_speaksToEverybody(text, showsPeople: facts.safety!.hasPeople))
        'topics ${_topics.findIn(words)}, calls ${_calls.findIn(words)}',
      if (_never.findIn(words) case final never when never.isNotEmpty)
        'never $never',
      if (_codes.any((c) => c.hasMatch(text)) || _hasLongNumber(text)) 'number',
      for (final m in rules.book.findSafety(read))
        if (m.meaning.headings.any(_papers.contains) &&
            !_alsoOnPosters.has(read.sublist(m.start, m.end)))
          'paper ${read.sublist(m.start, m.end)}',
      for (final m in rules.book.find(read))
        if (m.meaning.headings.any(_greets.contains) &&
            !_alsoOnPosters.has(read.sublist(m.start, m.end)))
          'greets ${read.sublist(m.start, m.end)}',
      if (rules.speaksOfFaith(text)) 'speaks of faith',
    ].join('; ');
  }

  static const Set<Heading> _papers = <Heading>{
    Heading.document,
    Heading.bill,
    Heading.ticket,
    Heading.medical,
    Heading.memorial,
  };

  static const Set<Heading> _greets = <Heading>{
    Heading.goodMorning,
    Heading.goodNight,
    Heading.birthday,
    Heading.wish,
    Heading.devotional,
    Heading.god,
    Heading.family,
  };

  /// An order, an account, an application. A phone number and a price are not.
  static bool _hasLongNumber(String text) => _number
      .allMatches(text.replaceAll(_phone, ' '))
      .any((m) => m[0]!.replaceAll(_noDigit, '').length >= 6);

  static const String _d = '[0-9०-९]';

  static final RegExp _phone = RegExp(
    '(?<!$_d)(?:\\+?91[ -]?|0)?[6-9६-९]$_d{4}[ -]?$_d{5}(?!$_d)|'
    '(?<!$_d)0$_d{2,4}[ -]$_d{6,8}(?!$_d)|(?<!$_d)1800[ -]?$_d{3}[ -]?$_d{3,4}',
  );
  static final RegExp _dayOrHour = RegExp(
    '$_d *(?:am|pm|बजे|baje)|$_d *(?:st|nd|rd|th)? *(?:jan|feb|mar|apr|may|jun|'
    'jul|aug|sep|oct|nov|dec|जन|फर|मार्च|अप्रै|मई|जून|जुल|अग|सित|अक्|नव|दिस)',
    caseSensitive: false,
  );
  static final RegExp _percent = RegExp('$_d *%');
  static final RegExp _number = RegExp('$_d(?:[ -]?$_d)*');
  static final RegExp _noDigit = RegExp('[^0-9०-९]');

  static final List<RegExp> _codes = <RegExp>[
    // "GV8841", "B-304", "Flat 402".
    RegExp(r'\b[A-Z]{2,5}[0-9]{4,}\b|\b[A-Z]-[0-9]{2,4}\b'),
    RegExp(
      r'\b(?:flat|slot|seat|row|gate|token) *(?:no\.? *)?[A-Z]?[ -]?[0-9]{1,4}\b'
      '(?! *(?:%|/-|off|rs|percent|bhk))',
      caseSensitive: false,
    ),
    // Two or three people with their marks.
    RegExp('[A-Za-z]+ $_d{2}%[ ,|]+[A-Za-z]+ $_d{2}%'),
    RegExp('(?:[A-Za-z]+ $_d{2,3}%?[ ,|]+){3}'),
  ];

  static final _Phrases _topics = _Phrases(posterTopics);
  static final _Phrases _calls = _Phrases(posterCalls);
  static final _Phrases _never = _Phrases(neverOnPosters);
  static final _Phrases _alsoOnPosters = _Phrases(alsoOnPosters);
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
