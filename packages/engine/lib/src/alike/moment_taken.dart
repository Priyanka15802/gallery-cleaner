/// When one of the person's own photos was taken, to the second. Two photos can
/// be compared only when [clock] is equal: some cameras write the time in London
/// into the name, others the time on the phone's screen.
typedef MomentTaken = ({DateTime at, String clock});

/// Shots of one moment are no further apart than this.
const Duration oneMoment = Duration(minutes: 1);

/// Null when nobody knows. After a move to a new phone [addedAt] is the time of
/// the move, and then only a name such as `IMG_20261223_101530.jpg` still says
/// it. [isCrowded] means that many images were added in that minute.
MomentTaken? momentTaken({
  required String name,
  required DateTime addedAt,
  required DateTime changedAt,
  required bool isCrowded,
}) {
  final match = _timeInName.firstMatch(name);
  if (match != null) {
    final [year, month, day, hour, minute, second] = <int>[
      for (final part in match.groups(<int>[2, 3, 4, 5, 6, 7]))
        int.parse(part!),
    ];
    final at = DateTime.utc(year, month, day, hour, minute, second);
    final isReal =
        at.month == month && at.day == day && hour < 24 && minute < 60;
    // A day later at most, for a phone that has crossed a time zone.
    if (isReal && at.isBefore(addedAt.toUtc().add(const Duration(days: 1)))) {
      return (at: at, clock: match.group(1)!);
    }
  }
  final isSure = !isCrowded && changedAt.difference(addedAt).abs() <= _saving;
  return isSure ? (at: addedAt, clock: byThePhone) : null;
}

/// The clock of a photo of which the phone's list says when it was taken.
const String byThePhone = 'phone';

/// The letters before the time, and the time itself.
final RegExp _timeInName = RegExp(
  r'^(\D*)(20\d{2})(\d{2})(\d{2})[-_]?(\d{2})(\d{2})(\d{2})',
);

/// So long a camera may work on a photo after it was taken.
const Duration _saving = Duration(minutes: 2);

/// Whether somebody has worked on a photo since it was taken. Mostly an app
/// then writes a new file, with a name of its own, or changes the file later.
/// What was changed before a move to a new phone, nobody can tell.
bool isEdited({
  required String name,
  required DateTime addedAt,
  required DateTime changedAt,
  required bool listKnowsEdits,
}) => listKnowsEdits
    ? changedAt.isAfter(addedAt)
    : _editedName.hasMatch(name) || changedAt.difference(addedAt) > _working;

/// So long the camera itself may work on it. An edit saved in the same file
/// can follow soon after, so this is shorter than [_saving].
const Duration _working = Duration(seconds: 30);

/// What the sensor saw, which some cameras save beside the photo. It is no
/// second shot, and whoever has it wants it.
bool isRaw(String name) => _rawName.hasMatch(name);

final RegExp _rawName = RegExp(
  r'\.(dng|raw|arw|cr[23]|nef|orf|rw2|raf|pef|srw)$',
  caseSensitive: false,
);

final RegExp _editedName = RegExp(
  r'edit|collage|snapseed|~\d|\(\d+\)|-0\d\.',
  caseSensitive: false,
);
