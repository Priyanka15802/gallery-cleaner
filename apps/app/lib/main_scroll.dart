import 'dart:typed_data';

import 'package:contracts/contracts.dart';
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

import 'src/app.dart';
import 'src/pretend_gallery.dart';
import 'src/routes.dart';

/// Only for a measurement on an emulator (B74): scrolls through 2,000 images
/// on Take a look. Not for `main`.
const String _name = String.fromEnvironment('NAME');

const List<(int, List<Reason>)> _looks = <(int, List<Reason>)>[
  (30, <Reason>[Reason.designedCard]),
  (75, <Reason>[Reason.greetingText]),
  (50, <Reason>[Reason.greetingText, Reason.designedCard]),
  (75, <Reason>[Reason.festivalText]),
  (40, <Reason>[Reason.designedCard]),
  (60, <Reason>[Reason.quoteText]),
  (65, <Reason>[Reason.birthdayText]),
];

class _Phone extends PretendGallery {
  _Phone()
    : super(count: 60, tick: Duration.zero, startAccess: PhotoAccess.full);

  final List<Finding> _images = <Finding>[
    for (var i = 0; i < 2000; i++)
      Finding(
        item: MediaItem(
          id: 'look-$i',
          source: MediaSource.whatsapp,
          bytes: 100000,
          width: 1080,
          height: 1080,
          addedAt: DateTime(2026, 12, 23).subtract(Duration(hours: i)),
        ),
        shelf: Shelf.notSure,
        confidence: _looks[i % 7].$1,
        reasons: <Reason>[Reason.receivedOnChat, ..._looks[i % 7].$2],
      ),
  ];

  final Map<int, Uint8List> _pictures = <int, Uint8List>{};

  Future<void> draw() async {
    for (var i = 0; i < 70; i++) {
      _pictures[i] = (await super.thumbnail('fake-$i'))!;
    }
  }

  @override
  Future<Uint8List?> thumbnail(String id, {int size = 256}) async =>
      _pictures[int.parse(id.split('-').last) % 70];

  @override
  Future<List<Finding>> findings(
    Shelf shelf, {
    int offset = 0,
    int limit = 120,
    String? festivalKey,
  }) async => shelf == Shelf.notSure
      ? _images.skip(offset).take(limit).toList()
      : super.findings(
          shelf,
          offset: offset,
          limit: limit,
          festivalKey: festivalKey,
        );
}

T? _find<T extends State>(bool Function(T) fits) {
  T? found;
  void look(Element element) {
    if (element is StatefulElement && element.state is T) {
      if (fits(element.state as T)) found = element.state as T;
    }
    element.visitChildren(look);
  }

  WidgetsBinding.instance.rootElement!.visitChildren(look);
  return found;
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final phone = _Phone();
  await phone.draw();
  runApp(
    GalleryApp(engine: phone, store: FakeStore(), locale: const Locale('en')),
  );
  await Future<void>.delayed(const Duration(seconds: 4));
  final navigator = _find<NavigatorState>((_) => true)!;
  final clock = Stopwatch()..start();
  navigator.pushNamed(Routes.review, arguments: Shelf.notSure).ignore();
  var opened = 0;
  while (clock.elapsed < const Duration(seconds: 5)) {
    await SchedulerBinding.instance.endOfFrame.timeout(
      const Duration(milliseconds: 50),
      onTimeout: () {},
    );
    if (opened == 0) {
      var tiles = 0;
      void look(Element element) {
        if (element.widget is ImageTile) tiles++;
        element.visitChildren(look);
      }

      WidgetsBinding.instance.rootElement!.visitChildren(look);
      if (tiles > 0) opened = clock.elapsedMilliseconds;
    }
  }
  final scroll = _find<ScrollableState>(
    (s) => s.position.axis == Axis.vertical && s.position.maxScrollExtent > 9999,
  )!.position;
  final build = <int>[];
  final raster = <int>[];
  void saw(List<FrameTiming> all) {
    for (final frame in all) {
      build.add(frame.buildDuration.inMicroseconds);
      raster.add(frame.rasterDuration.inMicroseconds);
    }
  }

  SchedulerBinding.instance.addTimingsCallback(saw);
  for (var way = 0; way < 6; way++) {
    await scroll.animateTo(
      way.isEven ? scroll.maxScrollExtent : 0,
      duration: const Duration(seconds: 5),
      curve: Curves.linear,
    );
  }
  await Future<void>.delayed(const Duration(seconds: 2));
  String all(List<int> times) {
    times.sort();
    String at(double share) =>
        (times[(times.length * share).ceil() - 1] / 1000).toStringAsFixed(1);
    return 'half ${at(0.5)} ms, 9 of 10 ${at(0.9)}, 99 of 100 ${at(0.99)}, '
        'slowest ${at(1)}, over 16 ms ${times.where((t) => t > 16000).length}';
  }

  // ignore: avoid_print
  print(
    'SCROLL $_name: opened after $opened ms, ${build.length} frames in 30 s, '
    'extent ${scroll.maxScrollExtent.round()}; build ${all(build)}; '
    'raster ${all(raster)} END',
  );
}
