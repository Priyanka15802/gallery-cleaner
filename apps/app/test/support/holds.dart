import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

import 'ear.dart';
import 'visit.dart';

/// One test for each look: every screen opens in it, and nothing is cut, hard
/// to press, hard to read or missing for a screen reader.
///
/// What is [known] and waits for somebody else is left out.
void everyScreenHolds(
  List<Look> looks, {
  bool Function(Look look, String name, String problem)? known,
}) {
  for (final look in looks) {
    testWidgets('every screen holds: $look', (tester) async {
      final spoken = tester.ensureSemantics();
      final problems = <String>[];

      void note(String name, Object? problem) {
        if (problem == null) return;
        if (known?.call(look, name, '$problem') ?? false) return;
        problems.add('$name: $problem');
      }

      await visitScreens(tester, look, (name) async {
        note(name, tester.takeException());
        for (final problem in cutWords().followedBy(badlyPlaced(look.size))) {
          note(name, problem);
        }
        // So tall that everything is in sight, because the rules below only
        // look at what is on the screen.
        tester.view.physicalSize = Size(
          look.size.width,
          // These two are the longest pages.
          name.startsWith('alike')
              ? 20000
              : look.textScale > 2 || name.startsWith('everything')
              ? 14000
              : 6000,
        );
        await tester.pump();
        note(name, tester.takeException());
        for (final problem in cutWords()) {
          note(name, problem);
        }
        for (final rule in <AccessibilityGuideline>[
          androidTapTargetGuideline,
          labeledTapTargetGuideline,
          textContrastGuideline,
        ]) {
          final result = await rule.evaluate(tester);
          if (!result.passed) note(name, result.reason);
        }
        for (final problem in <String>[
          ...hardToHear(tester),
          ...hardToPress(tester),
          ...await hardToSee(tester),
        ]) {
          note(name, problem);
        }
        tester.view.physicalSize = look.size;
        await tester.pump();
      });
      spoken.dispose();
      expect(problems.toSet().join('\n'), isEmpty);
    });
  }
}

/// What is hard to use on a wide or a low screen: long lines, buttons as wide
/// as a tablet, and pages with hardly any room left to scroll in.
Iterable<String> badlyPlaced(Size screen) sync* {
  for (final element in find.byType(RichText).evaluate()) {
    final box = element.renderObject;
    if (box is! RenderParagraph || !box.hasSize) continue;
    final words = box.text.toPlainText();
    final lines = box.getBoxesForSelection(
      TextSelection(baseOffset: 0, extentOffset: words.length),
    );
    if (lines.isEmpty) continue;
    final width =
        lines.map((line) => line.right).reduce(math.max) -
        lines.map((line) => line.left).reduce(math.min);
    if (width > KitSpace.page) {
      yield 'a line is ${width.round()} wide: "$words"';
    }
  }
  for (final element in find.byType(KitButton).evaluate()) {
    final box = element.renderObject! as RenderBox;
    final label = (element.widget as KitButton).label;
    if (box.size.width > KitSpace.page) {
      yield 'a button is ${box.size.width.round()} wide: "$label"';
    }
  }
  for (final bar in find.byType(Scaffold).evaluate()) {
    final below = (bar.widget as Scaffold).bottomNavigationBar;
    if (below == null) continue;
    final buttons = find.descendant(
      of: find.byWidget(below),
      matching: find.byType(KitButton),
    );
    for (final element in buttons.evaluate()) {
      final box = element.renderObject! as RenderBox;
      final place = box.localToGlobal(Offset.zero) & box.size;
      if (place.top < 0 ||
          place.left < 0 ||
          place.right > screen.width ||
          place.bottom > screen.height) {
        yield 'the bar below is off the screen: $place';
      }
    }
  }
  for (final element in find.byType(Scrollable).evaluate()) {
    if (axisDirectionToAxis((element.widget as Scrollable).axisDirection) !=
        Axis.vertical) {
      continue;
    }
    final height = (element.renderObject! as RenderBox).size.height;
    final state = (element as StatefulElement).state as ScrollableState;
    if (state.position.maxScrollExtent > 0 && height < 96) {
      yield 'only ${height.round()} are left to scroll in';
    }
  }
}

/// Texts that lost their end, or have a word broken in the middle.
Iterable<String> cutWords() sync* {
  for (final element in find.byType(RichText).evaluate()) {
    final box = element.renderObject;
    if (box is! RenderParagraph || !box.hasSize) continue;
    final words = box.text.toPlainText();
    if (box.didExceedMaxLines) yield 'cut off: "$words"';
    // A web address has no spaces, so it may go on in the next line.
    if (words.startsWith('https://')) continue;
    if (box.getMinIntrinsicWidth(double.infinity) > box.size.width + 0.5) {
      yield 'a word is broken: "$words"';
    }
  }
}
