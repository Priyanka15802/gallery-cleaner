// Track C, task C30, finding 3 in docs/input/safety3.md. Fails on main of
// 27 December 2026 (638f528). Copy it to
// apps/app/test/safety3_space_videos_test.dart.
//
// The policy in the app (and the website's privacy page) says: "The app looks
// at your videos only when you open Videos." Since B40 (#156), "Where the
// space is" calls `VideoApi.scanVideos()` (`readChatVideos` in
// lib/src/state/places.dart:51-71, called from space_screen.dart:59) whenever
// the phone already lets the app see every video. The person never opened
// Videos. This test passes once the page leaves videos alone, or once the
// policy says that "Where the space is" counts them too.

import 'dart:io';

import 'package:app/src/app.dart';
import 'package:contracts/contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/space_phone.dart';

/// Counts every look at the videos.
class _Phone extends SpacePhone {
  int videoSearches = 0;

  @override
  Stream<ScanProgress> scanVideos() {
    videoSearches++;
    return super.scanVideos();
  }
}

void main() {
  testWidgets('Where the space is does not look at videos, or the policy says '
      'that it does', (tester) async {
    final phone = _Phone();
    await tester.pumpWidget(
      GalleryApp(engine: phone, store: FakeStore(), locale: const Locale('en')),
    );
    await tester.pumpAndSettle();
    tester
        .state<NavigatorState>(find.byType(Navigator))
        .pushNamed('/space')
        .ignore();
    await tester.pumpAndSettle();

    final policy = File('assets/privacy/en.txt').readAsStringSync();
    final promise = policy.contains(
      'The app looks at your videos only when you open Videos.',
    );
    expect(
      phone.videoSearches == 0 || !promise,
      isTrue,
      reason:
          'Videos were looked at ${phone.videoSearches} times without the '
          'person opening Videos, and the policy says that this never happens.',
    );
  });
}
