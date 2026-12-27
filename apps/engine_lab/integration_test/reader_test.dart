import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'say.dart';

Future<void> _untilRead() async {
  while (!PlatformDispatcher.instance.semanticsEnabled) {
    await Future<void>.delayed(const Duration(milliseconds: 20));
  }
  say('the screen is being read');
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('waits', (_) async {
    await _untilRead();
    final clock = Stopwatch()..start();
    await untilNobodyReadsTheScreen();
    say('waited ${clock.elapsedMilliseconds} ms');
  });
  testWidgets('does not wait', (_) async {
    await _untilRead();
  });
}
