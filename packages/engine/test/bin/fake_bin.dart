import 'dart:io';

import 'package:engine/src/bin/bin_messages.g.dart';
import 'package:flutter/services.dart';

import '../scan/fake_phone.dart';

/// Android's bin over a pretend gallery, with a person who answers.
class FakeBin extends BinApi {
  FakeBin(this.images);

  /// The gallery of the [FakePhone]. Shared, so changes show in both.
  final Map<int, FakeImage> images;
  final Set<int> inside = <int>{};

  /// What the person says to each question. After these, always yes.
  final List<BinAnswer> answers = <BinAnswer>[];

  /// The phone leaves these as they are, even after a yes.
  final Set<int> stuck = <int>{};

  /// How many images each question was about.
  final List<int> questions = <int>[];

  /// Runs while the phone's question is open.
  Future<void> Function()? whileAsking;

  @override
  Future<List<BinRow>> look(List<int> ids) async => <BinRow>[
    for (final id in ids)
      if (images[id] case final image?)
        BinRow(
          id: id,
          name: image.name ?? 'image-$id.jpg',
          bytes: image.bytes,
          inBin: inside.contains(id),
          isFavourite: image.isFavourite,
        ),
  ];

  /// The phone does not say what is in its bin.
  bool isSilent = false;

  @override
  Future<List<InsideRow>> allInside() async => isSilent
      ? throw PlatformException(code: 'IOException')
      : <InsideRow>[
          for (final id in inside)
            InsideRow(
              id: id,
              folder: images[id]!.folder,
              name: '.trashed-1785000000-${images[id]!.name}',
              addedAtSeconds:
                  images[id]!.addedAt.millisecondsSinceEpoch ~/ 1000,
            ),
        ];

  @override
  Future<BinAnswer> moveIn(List<int> ids) => _ask(ids, inside.add);

  @override
  Future<BinAnswer> bringBack(List<int> ids) => _ask(ids, inside.remove);

  @override
  Future<BinAnswer> deleteForGood(List<int> ids) => _ask(ids, (id) {
    inside.remove(id);
    images.remove(id);
  });

  Future<BinAnswer> _ask(List<int> ids, void Function(int) change) async {
    if (ids.length > 2000) throw const FileSystemException('Too many');
    questions.add(ids.length);
    await whileAsking?.call();
    final answer = answers.isEmpty ? BinAnswer.yes : answers.removeAt(0);
    if (answer == BinAnswer.yes) {
      ids.where((id) => !stuck.contains(id)).forEach(change);
    }
    return answer;
  }
}
