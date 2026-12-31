import 'package:contracts/contracts.dart';

import '../gallery/media_source.dart';
import 'bin_messages.g.dart';

/// An image as the phone sees it now.
typedef FileInBin = ({String id, String name, int bytes, bool inBin});

/// A photo from the phone's own camera that is in the bin, whoever put it there.
typedef PhotoInside = ({String id, String name, DateTime addedAt});

/// An image or a video as the last listing had it.
typedef ListedFile = ({
  String id,
  String name,
  int bytes,
  DateTime changedAt,
  bool isFavourite,
});

/// The phone's side of the bin. Android and iPhone each have their own.
///
/// The phone asks the person once for each call that changes something, and it
/// may still leave some images as they were.
abstract interface class PhoneBin {
  /// Whether an app may look inside, bring images back and empty it. When
  /// false, [look] leaves out what is in the bin, and [bringBack] and
  /// [deleteForGood] are never called.
  bool get isOpenToApps;

  /// The most images the phone takes in one question.
  int get batchSize;

  /// Leaves out images that are gone or not shared with us.
  Future<List<FileInBin>> look(List<String> ids);

  /// Which of [known] are in the gallery now, as they were when we last listed
  /// them, and whether each is a favourite. Leaves out those that were edited.
  Future<Map<String, bool>> stillThere(List<ListedFile> known);

  /// Empty where [isOpenToApps] is false.
  Future<List<PhotoInside>> cameraPhotosInside();

  Future<BinAnswer> moveIn(List<String> ids);

  Future<BinAnswer> bringBack(List<String> ids);

  Future<BinAnswer> deleteForGood(List<String> ids);
}

final class AndroidBin implements PhoneBin {
  AndroidBin([BinApi? api]) : _api = api ?? BinApi();

  final BinApi _api;

  @override
  bool get isOpenToApps => true;

  /// Android refuses a longer list from apps built for Android 16 and later.
  @override
  int get batchSize => 2000;

  @override
  Future<List<FileInBin>> look(List<String> ids) async => <FileInBin>[
    for (final row in await _api.look(_numbers(ids)))
      (id: '${row.id}', name: row.name, bytes: row.bytes, inBin: row.inBin),
  ];

  @override
  Future<Map<String, bool>> stillThere(List<ListedFile> known) async {
    final files = <String, ListedFile>{for (final file in known) file.id: file};
    return <String, bool>{
      for (final row in await _api.look(_numbers(files.keys.toList())))
        if (files['${row.id}'] case final file?
            when !row.inBin && row.name == file.name && row.bytes == file.bytes)
          file.id: row.isFavourite,
    };
  }

  @override
  Future<List<PhotoInside>> cameraPhotosInside() async => <PhotoInside>[
    for (final row in await _api.allInside())
      if (row.name.replaceFirst(_inBin, '') case final name
          when mediaSourceOf(folder: row.folder, name: name) ==
              MediaSource.camera)
        (
          id: '${row.id}',
          name: name,
          addedAt: DateTime.fromMillisecondsSinceEpoch(
            row.addedAtSeconds * Duration.millisecondsPerSecond,
          ),
        ),
  ];

  /// Some phones show the name that the file has while it is in the bin.
  static final RegExp _inBin = RegExp(r'^\.trashed-\d+-');

  @override
  Future<BinAnswer> moveIn(List<String> ids) => _api.moveIn(_numbers(ids));

  @override
  Future<BinAnswer> bringBack(List<String> ids) =>
      _api.bringBack(_numbers(ids));

  @override
  Future<BinAnswer> deleteForGood(List<String> ids) =>
      _api.deleteForGood(_numbers(ids));

  /// An id that is not a number is no image of this phone.
  static List<int> _numbers(List<String> ids) =>
      ids.map(int.tryParse).nonNulls.toList();
}
