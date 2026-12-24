// Copies the name and the app id from brand/brand.json to the places that
// cannot read that file themselves. Run it inside apps/app:
//   dart run tool/brand.dart
import 'dart:convert';
import 'dart:io';

const String source = '../../brand/brand.json';
const String dartFile = 'lib/src/brand.g.dart';
const String iosFile = 'ios/Flutter/Brand.xcconfig';

/// File path to content. A test compares this with what is on disk.
Map<String, String> brandFiles() {
  final brand =
      jsonDecode(File(source).readAsStringSync()) as Map<String, dynamic>;
  String text(String key) => jsonEncode(brand[key]).replaceAll(r'$', r'\$');
  return <String, String>{
    dartFile:
        '''
// Made by tool/brand.dart from brand/brand.json. Do not edit.
// ignore_for_file: prefer_single_quotes
abstract final class Brand {
  static const String name = ${text('name')};
  static const String nameHindi = ${text('nameHindi')};
  static const String taglineEn = ${text('taglineEn')};
  static const String taglineHi = ${text('taglineHi')};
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
}
