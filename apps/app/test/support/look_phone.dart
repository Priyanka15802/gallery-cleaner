import 'dart:async';

import 'package:app/src/pretend_gallery.dart';
import 'package:contracts/contracts.dart';
import 'package:flutter/foundation.dart';

/// An image on Take a look, with what the engine says about it.
Finding onTakeALook(
  int number,
  int confidence,
  List<Reason> reasons, {
  List<Guard> guards = const <Guard>[],
}) => Finding(
  item: MediaItem(
    id: 'look-$number',
    source: MediaSource.whatsapp,
    bytes: 100000,
    width: 1080,
    height: 1080,
    addedAt: DateTime(2026, 12, 23, 9).subtract(Duration(hours: 5 * number)),
  ),
  shelf: Shelf.notSure,
  confidence: confidence,
  reasons: <Reason>[Reason.receivedOnChat, ...reasons],
  guards: guards,
);

/// What stands on Take a look for each kind of image, all mixed as they came.
const List<(int, List<Reason>)> everyLook = <(int, List<Reason>)>[
  (30, <Reason>[Reason.designedCard]),
  (75, <Reason>[Reason.greetingText]),
  (50, <Reason>[Reason.greetingText, Reason.designedCard]),
  (75, <Reason>[Reason.festivalText]),
  (40, <Reason>[Reason.designedCard]),
  (60, <Reason>[Reason.quoteText]),
  (65, <Reason>[Reason.birthdayText]),
];

/// The pretend gallery with [images] on Take a look.
class LookPhone extends PretendGallery {
  LookPhone(this.images)
    : super(count: 60, tick: Duration.zero, startAccess: PhotoAccess.full);

  /// Each kind of [everyLook] in turn.
  LookPhone.mixed(int count)
    : this(<Finding>[
        for (var i = 0; i < count; i++)
          onTakeALook(
            // Not i alone, or all pictures of a group would look the same.
            i + i ~/ everyLook.length,
            everyLook[i % everyLook.length].$1,
            everyLook[i % everyLook.length].$2,
          ),
      ]);

  List<Finding> images;

  /// Where the careful look for people finds somebody.
  final Set<String> withSomebody = <String>{};

  /// How many images have had that look so far. Null for all of them.
  final ValueNotifier<int?> looked = ValueNotifier<int?>(null);

  /// How many screens and searches wait for it now.
  int listeners = 0;

  CarefulLook get _look {
    final mine = <String>[
      for (final f in images)
        if (f.confidence > 40 && f.confidence != 50) f.item.id,
    ];
    final had = mine.take(looked.value ?? mine.length);
    return CarefulLook(
      passed: had.toSet().difference(withSomebody),
      waiting: mine.length - had.length,
    );
  }

  @override
  Stream<CarefulLook> lookCarefully() {
    late final StreamController<CarefulLook> out;
    void tell() {
      out.add(_look);
      if (looked.value == null) out.close();
    }

    out = StreamController<CarefulLook>(
      onListen: () {
        listeners++;
        looked.addListener(tell);
        tell();
      },
      onCancel: () {
        listeners--;
        looked.removeListener(tell);
      },
    );
    return out.stream;
  }

  @override
  Future<List<Finding>> findings(
    Shelf shelf, {
    int offset = 0,
    int limit = 120,
    String? festivalKey,
  }) async => shelf == Shelf.notSure
      ? images.skip(offset).take(limit).toList()
      : super.findings(
          shelf,
          offset: offset,
          limit: limit,
          festivalKey: festivalKey,
        );
}
