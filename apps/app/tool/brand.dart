// Copies the name, the app id and the icon from brand/ to the places that
// cannot read them from there, and the version from pubspec.yaml. Run it
// inside apps/app:
//   dart run tool/brand.dart
import 'dart:convert';
import 'dart:io';

const String source = '../../brand/brand.json';
const String dartFile = 'lib/src/brand.g.dart';
const String iosFile = 'ios/Flutter/Brand.xcconfig';

const String _res = 'android/app/src/main/res/drawable-xxxhdpi';

/// Icon pictures: where they go, and where they come from.
const Map<String, String> iconFiles = <String, String>{
  '$_res/icon_front.png': '../../brand/icons/android_foreground_432.png',
  '$_res/icon_one_colour.png': '../../brand/icons/android_one_colour_432.png',
  // Shown on the share card.
  'assets/icon.png': '../../brand/icons/icon_1024.png',
  'ios/Runner/Assets.xcassets/AppIcon.appiconset/icon_1024.png':
      '../../brand/icons/icon_1024.png',
};

/// File path to content. A test compares this with what is on disk.
Map<String, String> brandFiles() {
  final brand =
      jsonDecode(File(source).readAsStringSync()) as Map<String, dynamic>;
  String text(String key) => jsonEncode(brand[key]).replaceAll(r'$', r'\$');
  final version = RegExp(
    r'^version: (\S+)\+(\S+)$',
    multiLine: true,
  ).firstMatch(File('pubspec.yaml').readAsStringSync())!;
  return <String, String>{
    dartFile:
        '''
// Made by tool/brand.dart from brand/brand.json and pubspec.yaml. Do not edit.
// ignore_for_file: prefer_single_quotes
abstract final class Brand {
  static const String name = ${text('name')};
  static const String nameHindi = ${text('nameHindi')};
  static const String ownerName = ${text('ownerName')};
  static const String ownerNameHindi = ${text('ownerNameHindi')};
  static const String supportEmail = ${text('supportEmail')};
  static const String siteUrl = ${text('siteUrl')};
  static const String taglineEn = ${text('taglineEn')};
  static const String taglineHi = ${text('taglineHi')};
  static const String taglineMr = ${text('taglineMr')};
  static const String taglineGu = ${text('taglineGu')};
  static const String taglineBn = ${text('taglineBn')};
  static const String taglineTa = ${text('taglineTa')};
  static const String taglineTe = ${text('taglineTe')};
  static const String version = "${version[1]} (${version[2]})";
}
''',
    iosFile:
        '''
// Made by tool/brand.dart from brand/brand.json. Do not edit.
BRAND_NAME = ${brand['name']}
BRAND_APP_ID = ${brand['appId']}
''',
  };
}

void main() {
  for (final MapEntry<String, String> file in brandFiles().entries) {
    File(file.key).writeAsStringSync(file.value);
    stdout.writeln('Wrote ${file.key}');
  }
  for (final MapEntry<String, String> icon in iconFiles.entries) {
    File(icon.value).copySync(icon.key);
    stdout.writeln('Wrote ${icon.key}');
  }
}
