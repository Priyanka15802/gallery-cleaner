import 'dart:convert';
import 'dart:io';

import 'package:app/src/state/app_settings.dart';
import 'package:flutter_test/flutter_test.dart';

/// The iPhone closes an app that asks for photos without this sentence. It
/// cannot read our text files, so it holds copies.
void main() {
  String why(String language) =>
      (jsonDecode(File('lib/l10n/app_$language.arb').readAsStringSync())
              as Map<String, dynamic>)['permissionWhy']
          as String;

  test(
    'the iPhone says why it needs the photos, in every language it offers',
    () {
      final info = File('ios/Runner/Info.plist').readAsStringSync();
      expect(
        info,
        matches(
          RegExp(
            '<key>NSPhotoLibraryUsageDescription</key>\\s*'
            '<string>${RegExp.escape(why('en'))}</string>',
          ),
        ),
      );
      final project = File('ios/Runner.xcodeproj/project.pbxproj')
          .readAsStringSync();
      for (final language in languages.keys) {
        final file = '$language.lproj/InfoPlist.strings';
        expect(
          File('ios/Runner/$file').readAsStringSync(),
          contains('NSPhotoLibraryUsageDescription = "${why(language)}";'),
        );
        expect(project, contains('path = $file;'));
        expect(info, contains('<string>$language</string>'));
      }
    },
  );

  // Without these the engine says nothing and the search just waits.
  test('the iPhone may finish a search while it charges', () {
    final info = File('ios/Runner/Info.plist').readAsStringSync();
    expect(
      info,
      contains(r'<string>$(PRODUCT_BUNDLE_IDENTIFIER).finish-search</string>'),
    );
    expect(info, contains('<string>processing</string>'));
    expect(
      File('ios/Runner/AppDelegate.swift').readAsStringSync(),
      contains('EnginePlugin.finishSearchesWhileCharging'),
    );
  });

  // Without this, iOS lays its own sheet over the search after every start, for
  // whoever shared only some photos. The app has its own button for more.
  test('the iPhone does not ask for more photos by itself', () {
    expect(
      File('ios/Runner/Info.plist').readAsStringSync(),
      matches(
        RegExp(
          '<key>PHPhotoLibraryPreventAutomaticLimitedAccessAlert</key>'
          r'\s*<true/>',
        ),
      ),
    );
  });
}
