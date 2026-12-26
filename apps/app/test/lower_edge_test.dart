import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/visit.dart';

/// The room of an iPhone's line for going home.
const double _line = 34;

void main() {
  setUpAll(loadFonts);

  testWidgets('what scrolls goes on to the lower edge, and ends above the '
      'line for going home', (tester) async {
    // One pixel is one point on the phone that is visited.
    tester.view.viewPadding = const FakeViewPadding(bottom: _line);
    tester.view.padding = tester.view.viewPadding;
    addTearDown(tester.view.reset);
    final seen = <String>{};
    await visitScreens(tester, const Look(locale: Locale('en')), (name) async {
      if (!const <String>{
        'shelves',
        'settings',
        'how',
        'privacy',
        'source',
      }.contains(name)) {
        return;
      }
      seen.add(name);
      final page = tester.view.physicalSize.height;
      final list = find.byType(Scrollable).hitTestable().first;
      expect(tester.getRect(list).bottom, page, reason: name);
      final position = tester.state<ScrollableState>(list).position;
      if (position.maxScrollExtent == 0) return;
      final before = position.pixels;
      // A long page learns how long it is only on the way down.
      while (position.pixels < position.maxScrollExtent) {
        position.jumpTo(position.maxScrollExtent);
        await tester.pump();
      }
      for (final words in find.byType(Text).hitTestable().evaluate()) {
        expect(
          tester.getRect(find.byWidget(words.widget)).bottom,
          lessThanOrEqualTo(page - _line),
          reason: '$name: ${(words.widget as Text).data}',
        );
      }
      position.jumpTo(before);
      await tester.pump();
    });
    expect(seen, hasLength(5));
  });
}
