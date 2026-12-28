import '../bin/bin_messages.g.dart' show BinAnswer;
import '../bin/phone_bin.dart';
import 'iphone_messages.g.dart';

/// Recently Deleted in Photos. Apps can put images in, and nothing else: only
/// the person can bring them back or empty it.
final class IphoneBin implements PhoneBin {
  IphoneBin(this._photos);

  final IphoneApi _photos;

  @override
  bool get isOpenToApps => false;

  /// The phone names no limit, and each batch is one more question for the
  /// person.
  @override
  int get batchSize => 100000;

  @override
  Future<List<FileInBin>> look(List<String> ids) async => <FileInBin>[
    for (final row in await _photos.images(ids, const {}))
      (id: row.id, name: row.name ?? '', bytes: row.bytes ?? 0, inBin: false),
  ];

  @override
  Future<BinAnswer> moveIn(List<String> ids) async =>
      await _photos.moveToRecentlyDeleted(ids) == null
      ? BinAnswer.no
      : BinAnswer.yes;

  @override
  Future<BinAnswer> bringBack(List<String> ids) => throw _closed;

  @override
  Future<BinAnswer> deleteForGood(List<String> ids) => throw _closed;

  static UnsupportedError get _closed =>
      UnsupportedError('On an iPhone, only Photos can do this.');
}
