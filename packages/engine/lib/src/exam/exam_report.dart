import 'package:contracts/contracts.dart';

/// What the owner says about one image in his own exam (B66).
enum ExamAnswer { forward, mine, cantSay }

/// Where the app would show an image, the most daring place first.
enum ExamPlace {
  ticked('ticked'),
  onShelf('on a shelf for forwards, not ticked'),
  takeALook('in Take a look'),
  otherShelf('on another shelf (Devotional)'),
  keptSafe('on Kept safe'),
  nowhere('nowhere');

  const ExamPlace(this.label);

  final String label;

  static ExamPlace of(Finding? finding) => switch (finding?.shelf) {
    null => nowhere,
    _ when finding!.tickedInAdvance => ticked,
    Shelf.protected => keptSafe,
    Shelf.notSure => takeALook,
    Shelf.devotional => otherShelf,
    Shelf.goodMorning ||
    Shelf.copies ||
    Shelf.festivals ||
    Shelf.birthdays ||
    Shelf.quotes => onShelf,
  };
}

/// One image that was answered. Never leaves the phone.
final class ExamImage {
  const ExamImage({
    required this.id,
    required this.answer,
    required this.place,
    this.reasons = const <String>{},
  });

  final String id;
  final ExamAnswer answer;
  final ExamPlace place;

  /// Why it has no tick, in the engine's own fixed words.
  final Set<String> reasons;
}

/// The result of an exam. [toString] is the only part that may leave the phone:
/// it holds counts and fixed words, and nothing that belongs to one image.
final class ExamReport {
  const ExamReport({
    required this.days,
    required this.rules,
    required this.found,
    required this.drawn,
    required this.gone,
    required this.images,
  });

  /// Which days were chosen, never as a date.
  final String days;

  /// The number that goes up with better rules (`ScanStore.version`).
  final int rules;

  /// Images from chats on those days, and how many of them are in the exam.
  final int found;
  final int drawn;

  /// Answered, but no longer in the gallery, so nothing below counts them.
  final int gone;
  final List<ExamImage> images;

  List<ExamImage> of(ExamAnswer answer) =>
      images.where((image) => image.answer == answer).toList();

  /// Where the owner and the engine disagree: first his own images that a clean
  /// could take, the ticked ones before all others, then the forwards without a
  /// tick, those that the app does not offer at all before the others.
  List<ExamImage> get disagreements => <ExamImage>[
    for (final place in ExamPlace.values)
      if (place != ExamPlace.keptSafe && place != ExamPlace.nowhere)
        ...of(ExamAnswer.mine).where((image) => image.place == place),
    for (final place in ExamPlace.values.reversed)
      if (place != ExamPlace.ticked)
        ...of(ExamAnswer.forward).where((image) => image.place == place),
  ];

  @override
  String toString() {
    final forwards = of(ExamAnswer.forward);
    final mine = of(ExamAnswer.mine);
    final reasons = <String, int>{};
    for (final image in forwards) {
      if (image.place == ExamPlace.ticked) continue;
      for (final reason in image.reasons) {
        reasons.update(reason, (n) => n + 1, ifAbsent: () => 1);
      }
    }
    final sorted = reasons.entries.toList()
      ..sort((a, b) {
        final most = b.value.compareTo(a.value);
        return most != 0 ? most : a.key.compareTo(b.key);
      });
    return <String>[
      'Rules: $rules',
      'Days: $days',
      'Images from chats on those days: $found, in the exam: $drawn',
      'Answered: ${images.length + gone}'
          '${gone > 0 ? ', no longer on the phone: $gone' : ''}',
      'Forwards: ${forwards.length}',
      ..._places(forwards),
      if (sorted.isNotEmpty)
        'Why forwards were not ticked (one can have several reasons):',
      for (final MapEntry(:key, :value) in sorted) '  $key: $value',
      'My own: ${mine.length}',
      ..._places(mine),
      "Can't say: ${of(ExamAnswer.cantSay).length}",
    ].join('\n');
  }

  static Iterable<String> _places(List<ExamImage> images) => <String>[
    for (final place in ExamPlace.values)
      '  ${place.label}: ${images.where((i) => i.place == place).length}',
  ];
}
