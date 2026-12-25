import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The iPhone closes an app that asks for photos without this sentence. It
/// cannot read our text files, so it holds copies.
void main() {
  String why(String language) =>
      (jsonDecode(File('lib/l10n/app_$language.arb').readAsStringSync())
              as Map<String, dynamic>)['permissionWhy']
          as String;

  test('the iPhone says why it needs the photos, in every language', () {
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
    final texts = Directory('lib/l10n').listSync().map((f) => f.path);
    final languages = <String>[
      for (final path in texts)
        ?RegExp(r'app_(\w+)\.arb$').firstMatch(path)?[1],
    ];
    expect(languages, containsAll(<String>['en', 'hi', 'mr']));
    for (final language in languages) {
      final file = '$language.lproj/InfoPlist.strings';
      expect(
        File('ios/Runner/$file').readAsStringSync(),
        contains('NSPhotoLibraryUsageDescription = "${why(language)}";'),
      );
      expect(project, contains('path = $file;'));
      expect(info, contains('<string>$language</string>'));
    }
  });
}
