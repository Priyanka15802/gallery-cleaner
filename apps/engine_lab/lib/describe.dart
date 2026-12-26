import 'dart:typed_data';

import 'package:contracts/contracts.dart';

/// Turns any engine answer into a few plain lines for the lab screen.
String describe(Object? value) => switch (value) {
  null => 'Done, nothing returned',
  final Enum e => e.name,
  final Uint8List bytes => '${bytes.length} bytes',
  final ScanProgress p =>
    '${p.stage.name}: ${p.done} of ${p.total}, '
        'found ${p.foundCount} (${describeSize(p.foundBytes)})',
  final BinResult r =>
    r.cancelledByPerson
        ? 'The person said no'
        : 'changed ${r.changedIds.length}, failed ${r.failedIds.length}, '
              '${describeSize(r.bytes)}',
  final BinState s =>
    '${s.count} in the bin, ${describeSize(s.bytes)}, '
        'can restore: ${s.canRestoreInApp}, can empty: ${s.canEmptyInApp}',
  final ShelfSummary s =>
    '${s.shelf.name}: ${s.count} (${describeSize(s.bytes)}), '
        'ticked ${s.tickedCount} (${describeSize(s.tickedBytes)})',
  final VideoSummary v =>
    '${v.count} videos (${describeSize(v.bytes)}), '
        'ticked ${v.tickedCount} (${describeSize(v.tickedBytes)})',
  final FestivalSummary f => '${f.key}: ${f.count} (${describeSize(f.bytes)})',
  final Finding f =>
    '${f.item.id}, ${f.item.source.name}, '
        '${f.item.isVideo ? '${describeSize(f.item.bytes)}, ' : ''}'
        '${f.confidence}'
        '${f.tickedInAdvance ? ', ticked' : ''}'
        '${f.reasons.isEmpty ? '' : ', why: ${_names(f.reasons)}'}'
        '${f.guards.isEmpty ? '' : ', guards: ${_names(f.guards)}'}',
  final Map<MediaSource, int> counts => <String>[
    '${counts.values.fold(0, (sum, n) => sum + n)} images',
    for (final source in MediaSource.values)
      if (counts[source] case final n?) '${source.name}: $n',
  ].join('\n'),
  final Map<MediaSource, PlaceSummary> places => <String>[
    for (final source in MediaSource.values)
      if (places[source] case final place?)
        '${source.name}: ${describePlace(place)}',
  ].join('\n'),
  final List<Object?> list when list.isEmpty => 'Empty list',
  final List<Object?> list => <String>[
    '${list.length} in the list',
    ...list.take(_shown).map(describe),
    if (list.length > _shown) 'and ${list.length - _shown} more',
  ].join('\n'),
  _ => '$value',
};

const int _shown = 10;

String _names(List<Enum> values) => values.map((v) => v.name).join(' ');

/// Zero bytes for images that are there means that nobody knows their size.
String describePlace(PlaceSummary place) =>
    '${place.count}, '
    '${place.count > 0 && place.bytes == 0 ? 'size not known' : describeSize(place.bytes)}';

String describeSize(int bytes) => bytes < 1000000
    ? '${(bytes / 1000).toStringAsFixed(0)} KB'
    : '${(bytes / 1000000).toStringAsFixed(1)} MB';

String describeTime(Duration time) =>
    '${(time.inMicroseconds / 1000).toStringAsFixed(1)} ms';

/// Such as `8.2 s` or `4 min 12 s`.
String describeLong(Duration time) => time < const Duration(minutes: 1)
    ? '${(time.inMilliseconds / 1000).toStringAsFixed(1)} s'
    : '${time.inMinutes} min ${time.inSeconds % 60} s';
