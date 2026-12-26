/// What kind of words is on an image. One image can have several.
enum WordKind {
  greeting('a greeting'),
  festival('a festival'),
  birthday('a birthday'),
  quote('a quote'),
  faith('a word of faith');

  const WordKind(this.label);

  final String label;
}

/// Why an image with such words was not ticked.
enum WhyNot {
  face('a face or a person'),
  paper('a paper'),
  camera('taken with a camera'),
  chosen('kept, favourite, filed or brought back by the person'),
  faith('words of faith'),
  message(
    'a message: news to somebody, a time, a price, a phone number, a notice',
  ),
  name('a name on a birthday card'),
  unclear('a festival or a quote that is not clear'),
  joke('a joke'),
  unread('words that the phone could not read'),
  screenshot('a screenshot'),
  unfamiliar('unfamiliar words', isAboutPoints: true),
  tooMany('too many words', isAboutPoints: true),
  paperWords('everyday words that papers use', isAboutPoints: true),
  tooFew('too few points without any of these', isAboutPoints: true),
  staying('the copy that stays'),
  secondLook('still waits for the second look');

  const WhyNot(this.label, {this.isAboutPoints = false});

  final String label;

  /// It only takes points away, and enough others would make up for it.
  final bool isAboutPoints;
}

/// What the rules saw on one image, without any of its words.
final class Explanation {
  const Explanation({
    required this.wordCount,
    required this.kinds,
    required this.isTicked,
    this.reasons = const <WhyNot>{},
    this.missingPoints = 0,
  });

  final int wordCount;
  final Set<WordKind> kinds;
  final bool isTicked;

  /// Empty when it is ticked, or when none of [kinds] is there.
  final Set<WhyNot> reasons;

  /// How many points a tick would still need. Zero when points are not what
  /// is missing.
  final int missingPoints;
}
