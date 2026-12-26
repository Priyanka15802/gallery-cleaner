import 'dart:math' as math;
import 'dart:typed_data';

import 'package:app/src/widgets/gallery_drawing.dart';
import 'package:app/src/widgets/share_card.dart';
import 'package:app/src/widgets/year_cards.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

/// One stop of a screen reader: what it says there, and where on the screen.
class Stop {
  Stop(this.data, this.place, {required this.holdsOthers});

  final SemanticsData data;
  final Rect place;

  /// Has stops of its own inside.
  final bool holdsOthers;

  String get words => <String>[
    data.label,
    data.value,
    if (data.tooltip != data.label) data.tooltip,
  ].where((words) => words.trim().isNotEmpty).join('\n');

  bool get canPress =>
      data.hasAction(SemanticsAction.tap) ||
      data.hasAction(SemanticsAction.longPress);

  bool get isImage => data.flagsCollection.isImage;
  bool get isHeading => data.flagsCollection.isHeader;
  bool get isLive => data.flagsCollection.isLiveRegion;

  /// Closes what lies above the page. It is read last, wherever it is.
  bool get _closes => data.hasAction(SemanticsAction.dismiss);

  /// Stands for a whole page, and is only read out when that opens.
  bool get _isPage => data.flagsCollection.scopesRoute;
}

/// Every stop, in the order in which a screen reader goes through them.
List<Stop> stops(WidgetTester tester) {
  final all = <Stop>[];
  void visit(SemanticsNode node, Matrix4 above) {
    if (node.isInvisible || node.flagsCollection.isHidden) return;
    final here = above.clone();
    if (node.transform case final Matrix4 moved) here.multiply(moved);
    final children = node.mergeAllDescendantsIntoThisNode
        ? const <SemanticsNode>[]
        : node.debugListChildrenInOrder(DebugSemanticsDumpOrder.traversalOrder);
    all.add(
      Stop(
        node.getSemanticsData(),
        MatrixUtils.transformRect(here, node.rect),
        holdsOthers: children.isNotEmpty,
      ),
    );
    for (final child in children) {
      visit(child, here);
    }
  }

  final view = tester.binding.renderViews.single;
  visit(view.owner!.semanticsOwner!.rootSemanticsNode!, Matrix4.identity());
  return all;
}

/// What someone who only listens would not understand.
Iterable<String> hardToHear(WidgetTester tester) sync* {
  final all = stops(tester);
  final buttons = <String>{};
  Stop? before;
  for (final stop in all) {
    final words = stop.words;
    if (words.isEmpty) {
      if (stop.isLive) yield 'news without words at ${stop.place}';
      if (stop.canPress || stop.isImage) {
        yield 'nothing is said for what is at ${stop.place}';
      }
      continue;
    }
    if (stop._isPage) continue;
    if (stop.isHeading && words.contains('\n')) {
      yield 'a heading goes on into the text below it: "$words"';
    }
    if (stop.holdsOthers) {
      yield 'these words are read before what stands above them: "$words"';
    }
    // Images may share a day. Two buttons may not share a name.
    if (stop.data.flagsCollection.isButton &&
        !stop.isImage &&
        !buttons.add(words)) {
      yield 'two buttons are called "$words"';
    }
    if (stop._closes) continue;
    if (before != null &&
        stop.place.bottom <= before.place.top + 1 &&
        stop.place.left < before.place.right) {
      yield '"${before.words}" is read before "$words", which stands above it';
    }
    before = stop;
  }
  if (!all.any((stop) => stop.isHeading)) yield 'there is no heading';
  if (KitHeading.namesScreens &&
      !all.any(
        (stop) => stop.data.flagsCollection.namesRoute && stop.words.isNotEmpty,
      )) {
    yield 'the screen does not say its name when it opens';
  }

  final said = _plain(all.map((stop) => stop.words).join('\n'));
  for (final element in _seen()) {
    final words = _wordsOf(element);
    if (_isIcon(words) || words == '•' || _isDrawn(element)) continue;
    if (!said.contains(_plain(words))) yield 'seen but never said: "$words"';
  }
}

/// Whatever a finger can press has to be at least 48 by 48. Flutter's own rule
/// leaves out everything that touches the edge of the screen.
Iterable<String> hardToPress(WidgetTester tester) sync* {
  bool isSmall(Size size) =>
      size.width < KitSpace.touch - 0.01 || size.height < KitSpace.touch - 0.01;
  for (final stop in stops(tester)) {
    if (stop.canPress && !stop._closes && isSmall(stop.place.size)) {
      yield '"${stop.words}" is only ${stop.place.size} to press';
    }
  }
  // Those that a screen reader reaches in another way.
  for (final element in find.byType(GestureDetector).evaluate()) {
    final widget = element.widget as GestureDetector;
    if (widget.onTap == null && widget.onLongPress == null) continue;
    // Flutter's buttons reach further than their ink. They are stops above.
    if (element.findAncestorWidgetOfExactType<InkWell>() != null ||
        element.findAncestorWidgetOfExactType<InkResponse>() != null ||
        element.findAncestorWidgetOfExactType<Switch>() != null) {
      continue;
    }
    final size = (element.renderObject! as RenderBox).size;
    if (isSmall(size)) yield 'something is only $size to press';
  }
}

/// Words that stand out less than 4.5 to 1 from what is behind them, and
/// signs less than 3 to 1. Measured on the drawn screen, also for large words
/// and for buttons that rest, which Flutter's own rule lets off.
Future<List<String>> hardToSee(WidgetTester tester) async {
  assert(tester.view.devicePixelRatio == 1, 'places are measured in pixels');
  final view = tester.binding.renderViews.single;
  final picture = await tester.runAsync(() async {
    final image = await (view.debugLayer! as OffsetLayer).toImage(
      Offset.zero & view.size,
    );
    final data = (await image.toByteData())!;
    final size = (image.width, image.height);
    image.dispose();
    return (data, size);
  });
  final (data, (width, height)) = picture!;
  final problems = <String>[];
  for (final element in _seen()) {
    final box = element.renderObject! as RenderBox;
    final place = MatrixUtils.transformRect(
      box.getTransformTo(null),
      Offset.zero & box.size,
    ).intersect(Offset.zero & Size(width * 1.0, height * 1.0));
    if (place.isEmpty) continue;
    final words = _wordsOf(element);
    if (words.trim().isEmpty || _isDrawn(element) || _isArriving(element)) {
      continue;
    }
    final icon = _isIcon(words);
    final ratio = _contrast(
      data,
      width,
      place,
      // Its lines are too thin to be measured.
      ink: icon ? (element.widget as RichText).text.style?.color : null,
    );
    final least = icon ? 3.0 : 4.5;
    if (ratio < least - 0.01) {
      problems.add('only ${ratio.toStringAsFixed(1)} to 1: "$words"');
    }
  }
  return problems;
}

/// The most common colour is the ground. The letters are the colour that
/// stands out most from it: their edges are softer than they are.
double _contrast(ByteData data, int width, Rect place, {Color? ink}) {
  final colours = <int, int>{};
  for (var y = place.top.floor(); y < place.bottom.floor(); y++) {
    for (var x = place.left.floor(); x < place.right.floor(); x++) {
      final colour = data.getUint32((y * width + x) * 4);
      colours[colour] = (colours[colour] ?? 0) + 1;
    }
  }
  if (colours.isEmpty) return double.infinity;
  Color colour(int rgba) =>
      Color.fromARGB(255, rgba >> 24 & 255, rgba >> 16 & 255, rgba >> 8 & 255);
  final ground = colour(
    colours.entries.reduce((a, b) => a.value >= b.value ? a : b).key,
  );
  final behind = ground.computeLuminance();
  final inks = ink == null
      ? colours.keys.map(colour)
      : <Color>[Color.alphaBlend(ink, ground)];
  return inks
      .map((ink) => ink.computeLuminance())
      .map(
        (ink) =>
            (math.max(ink, behind) + 0.05) / (math.min(ink, behind) + 0.05),
      )
      .reduce(math.max);
}

/// The words a person can see now. Not those behind a sheet, or kept only for
/// their room.
Iterable<Element> _seen() => find.byType(RichText).hitTestable().evaluate();

String _wordsOf(Element element) =>
    (element.widget as RichText).text.toPlainText();

String _plain(String words) => words.replaceAll(RegExp(r'\s+'), ' ').trim();

/// Icons are letters of a font of their own.
bool _isIcon(String words) =>
    words.runes.length == 1 &&
    words.runes.single >= 0xE000 &&
    words.runes.single <= 0x10FFFF;

/// Words in a picture. The picture has a name of its own, or is decoration.
bool _isDrawn(Element element) {
  var drawn = false;
  element.visitAncestorElements((above) {
    final widget = above.widget;
    drawn =
        widget is GalleryDrawing ||
        widget is PhotosStayDrawing ||
        widget is ShareCard ||
        widget is YearCard;
    return !drawn;
  });
  return drawn;
}

/// Still fading in.
bool _isArriving(Element element) {
  if (element.findAncestorWidgetOfExactType<KitArrive>() == null) return false;
  final fading = element.findAncestorWidgetOfExactType<Opacity>();
  return fading != null && fading.opacity < 1;
}
