// Track C, task C30, finding 3 in docs/input/safety3.md: on Android, "Where the
// space is" counts the videos from chats, so the policy may not say that the app
// looks at videos only when the person opens Videos.

import 'dart:io';

import 'package:app/src/app.dart';
import 'package:app/src/screens/privacy_screen.dart';
import 'package:contracts/contracts.dart';
import 'package:flutter/foundation.dart';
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

    final policy = privacyLines(
      File('assets/privacy/en.txt').readAsStringSync(),
      iPhone: false,
    );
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

  testWidgets('on an iPhone it does not look at videos, as the policy says', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    try {
      final phone = _Phone();
      await tester.pumpWidget(
        GalleryApp(
          engine: phone,
          store: FakeStore(),
          locale: const Locale('en'),
        ),
      );
      await tester.pumpAndSettle();
      tester
          .state<NavigatorState>(find.byType(Navigator))
          .pushNamed('/space')
          .ignore();
      await tester.pumpAndSettle();
      expect(phone.videoSearches, 0);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
    final policy = privacyLines(
      File('assets/privacy/en.txt').readAsStringSync(),
      iPhone: true,
    );
    expect(
      policy,
      contains('The app looks at your videos only when you open Videos.'),
    );
  });
}
