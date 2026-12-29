import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:contracts/contracts.dart';
import 'package:sqflite/sqflite.dart' show DatabaseFactory;

import '../gallery/gallery_reader.dart';
import '../scan/reading_order.dart';
import '../scan/scan_store.dart';
import '../scan/staged_scan.dart';
import '../scan/year_count.dart';
import 'exam_report.dart';

/// The days of an exam, from [from] on and before [until].
final class ExamDays {
  const ExamDays(this.label, this.from, [this.until]);

  /// Goes into the copied text, so it never names a date that the owner chose.
  final String label;
  final DateTime from;

  /// Null for "until now".
  final DateTime? until;

  bool contains(DateTime time) =>
      !time.isBefore(from) && (until == null || time.isBefore(until!));

  /// The choices that need no calendar.
  static List<ExamDays> choices(DateTime now) => <ExamDays>[
    ExamDays('since 31 December, noon', DateTime(2026, 12, 31, 12)),
    ExamDays('the last seven days', DateTime(now.year, now.month, now.day - 6)),
    // From the day before Dhanteras to Bhai Dooj.
    ExamDays(
      'the week of Diwali 2026',
      DateTime(2026, 11, 5),
      DateTime(2026, 11, 12),
    ),
  ];

  static ExamDays oneDay(DateTime day) => ExamDays(
    'one day of my own choice',
    DateTime(day.year, day.month, day.day),
    DateTime(day.year, day.month, day.day + 1),
  );
}

/// An exam that was begun. Kept in a file on the phone, outside its backup.
final class ExamPaper {
  ExamPaper({
    required this.days,
    required this.found,
    required this._sizes,
    required this.answers,
  });

  factory ExamPaper._fromJson(Map<String, Object?> json) => ExamPaper(
    days: json['days']! as String,
    found: json['found']! as int,
    sizes: (json['images']! as Map<String, Object?>).cast<String, int>(),
    answers: <String, ExamAnswer>{
      for (final MapEntry(:key, :value)
          in (json['answers']! as Map<String, Object?>).entries)
        key: ExamAnswer.values.byName(value! as String),
    },
  );

  Map<String, Object?> _toJson() => <String, Object?>{
    'days': days,
    'found': found,
    'images': _sizes,
    'answers': <String, String>{
      for (final MapEntry(:key, :value) in answers.entries) key: value.name,
    },
  };

  final String days;

  /// How many images came from chats on those days.
  final int found;

  /// The images in the order in which they are shown, with their size in bytes.
  /// Zero when the phone's list does not say it.
  final Map<String, int> _sizes;
  final Map<String, ExamAnswer> answers;

  late final List<String> ids = List<String>.unmodifiable(_sizes.keys);

  ExamAnswer? answerTo(String id) => answers[id];
  int get answered => answers.length;

  /// The place of the first image without an answer. The number of images when
  /// all have one.
  int get next {
    final at = ids.indexWhere((id) => !answers.containsKey(id));
    return at < 0 ? ids.length : at;
  }
}

/// The owner's own exam (B66), for the lab app only: he says about images from
/// his own chats which ones are forwards, and this compares it with what the
/// app would do. It has a database of its own, tells the phone nothing about its
/// search, and never moves, deletes or keeps an image.
class OwnExam {
  OwnExam({
    required this.gallery,
    required this.newScan,
    required this.openStore,
    required this.databases,
    required this.folder,
  });

  final Gallery gallery;

  /// The same search as the app's, in another gallery.
  final StagedScan Function(Gallery gallery) newScan;
  final Future<ScanStore> Function(String path) openStore;
  final DatabaseFactory Function() databases;
  final Future<String> Function() folder;

  List<GalleryImage>? _listed;
  ExamPaper? _paper;
  StagedScan? _scan;
  Future<void> _searched = Future<void>.value();
  Future<ScanStore>? _store;
  Future<void> _saved = Future<void>.value();

  Future<String> _database() async => '${await folder()}/own_exam.db';
  Future<File> _file() async => File('${await folder()}/own_exam.json');

  /// The exam that was begun earlier, or null.
  Future<ExamPaper?> open() async {
    if (_paper case final paper?) return paper;
    final file = await _file();
    if (!file.existsSync()) return null;
    return _paper = ExamPaper._fromJson(
      jsonDecode(await file.readAsString()) as Map<String, Object?>,
    );
  }

  /// Lists the images from chats, and says how many images the phone has named
  /// so far. Opens none.
  Future<void> list({void Function(int seen)? onSeen}) async {
    final listed = <GalleryImage>[];
    var seen = 0;
    await for (final page in gallery.pages()) {
      onSeen?.call(seen += page.length);
      listed.addAll(
        page.where((image) => ReadingOrder.chats.contains(image.item.source)),
      );
    }
    _listed = listed;
  }

  /// How many of them came on these days.
  int count(ExamDays days) => _on(days).length;

  Iterable<GalleryImage> _on(ExamDays days) =>
      (_listed ?? const <GalleryImage>[]).where(
        (image) => days.contains(
          cameAt(name: image.name, addedAt: image.item.addedAt),
        ),
      );

  /// Begins a new exam with at most [most] images, and forgets the last one.
  /// They come in a random order, so that half an exam is a fair draw too.
  Future<ExamPaper> begin(ExamDays days, int most, {Random? random}) async {
    final all = _on(days).toList();
    await erase();
    final drawn = List.of(all)..shuffle(random);
    final paper = ExamPaper(
      days: days.label,
      found: all.length,
      sizes: <String, int>{
        for (final image in drawn.take(most)) image.item.id: image.item.bytes,
      },
      answers: <String, ExamAnswer>{},
    );
    _paper = paper;
    await _save(paper);
    return paper;
  }

  /// Searches the images of the exam, or goes on with that. When all have been
  /// opened it only lists the gallery again. The numbers are those of the exam's
  /// own images, from the first moment on.
  Stream<ScanProgress> search() async* {
    stop();
    final turn = _turn;
    while (_erasing != null) {
      await _erasing;
    }
    final before = _searched;
    final over = Completer<void>();
    // Before the next wait, so that nobody erases what this one opens.
    _searched = over.future;
    try {
      await before;
      final paper = await open();
      if (paper == null || turn != _turn) {
        yield const ScanProgress(
          stage: ScanStage.cancelled,
          done: 0,
          total: 0,
          foundCount: 0,
          foundBytes: 0,
        );
        return;
      }
      ScanProgress ofExam(ScanProgress now, int done) => ScanProgress(
        stage: now.stage,
        done: done,
        total: paper.ids.length,
        foundCount: now.foundCount,
        foundBytes: now.foundBytes,
        rest: now.rest,
      );
      final scan = _scan = newScan(_ExamGallery(gallery, paper._sizes));
      ScanStore? store;
      Future<ScanStore> openNotes() async => store = await _opened();
      var done = 0;
      await for (final now in scan.run(openNotes, fresh: false)) {
        done = await store?.doneOf(paper.ids) ?? done;
        yield ofExam(now, done);
      }
    } finally {
      over.complete();
    }
  }

  /// Goes up with every [stop], also for a search that has not begun yet.
  int _turn = 0;

  void stop() {
    _turn++;
    _scan?.stop();
  }

  Future<ScanStore> _opened() async {
    final opening = _store ??= _database().then(openStore);
    try {
      return await opening;
    } catch (_) {
      // Let the next call try again.
      if (identical(_store, opening)) _store = null;
      rethrow;
    }
  }

  Future<void> answer(String id, ExamAnswer answer) async {
    final paper = _paper!;
    paper.answers[id] = answer;
    await _save(paper);
  }

  /// One after another, and never half a file.
  Future<void> _save(ExamPaper paper) {
    final text = jsonEncode(paper._toJson());
    return _saved = _saved.catchError((_) {}).then((_) async {
      final file = await _file();
      final draft = File('${file.path}.new');
      await draft.writeAsString(text, flush: true);
      await draft.rename(file.path);
    });
  }

  /// Compares the answers so far with what the app would do now.
  Future<ExamReport> report() async {
    final paper = (await open())!;
    final answered = <String>[
      for (final id in paper.ids)
        if (paper.answerTo(id) != null) id,
    ];
    final judged = await (await _opened()).judged(answered);
    return ExamReport(
      days: paper.days,
      rules: ScanStore.version,
      found: paper.found,
      drawn: paper.ids.length,
      gone: answered.length - judged.length,
      images: <ExamImage>[
        for (final id in answered)
          if (judged[id] case final image?)
            ExamImage(
              id: id,
              answer: paper.answerTo(id)!,
              place: ExamPlace.of(image.finding),
              reasons: image.reasons,
            ),
      ],
    );
  }

  /// Forgets the exam, its answers and everything that was read for it.
  Future<void> erase() =>
      _erasing ??= _erase().whenComplete(() => _erasing = null);

  Future<void>? _erasing;

  Future<void> _erase() async {
    stop();
    await _searched;
    await _saved.catchError((_) {});
    try {
      await (await _store)?.close();
    } catch (_) {
      // It could not be opened, so there is nothing to close.
    }
    _store = null;
    _paper = null;
    await databases().deleteDatabase(await _database());
    final file = await _file();
    if (file.existsSync()) await file.delete();
  }
}

/// Only the images of the exam, and every other image with as many bytes as one
/// of them, wherever it is: it may be an equal file, and then the app shows both
/// as copies.
final class _ExamGallery implements Gallery {
  _ExamGallery(this._all, this._sizes);

  final Gallery _all;
  final Map<String, int> _sizes;

  @override
  Stream<List<GalleryImage>> pages({KnownImages? known}) async* {
    final sizes = _sizes.values.where((bytes) => bytes > 0).toSet();
    await for (final page in _all.pages(known: known)) {
      final wanted = <GalleryImage>[
        for (final image in page)
          if (_sizes.containsKey(image.item.id) ||
              sizes.contains(image.item.bytes))
            image,
      ];
      if (wanted.isNotEmpty) yield wanted;
    }
  }
}
