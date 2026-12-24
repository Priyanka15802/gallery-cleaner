import 'dart:convert';
import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/ui_kit.dart';

/// Android and iPhone cannot read the kit, so they hold copies of one colour.
/// An old copy would make the phone flash each time the app opens.
void main() {
  String hex(Color color) =>
      color.toARGB32().toRadixString(16).substring(2).toUpperCase();

  test('Android opens on the background of the app', () {
    for (final (folder, colors) in [
      ('values', KitColors.light),
      ('values-night', KitColors.dark),
    ]) {
      final file = File('android/app/src/main/res/$folder/colors.xml');
      expect(
        file.readAsStringSync(),
        contains('"launch_back">#${hex(colors.background)}<'),
      );
    }
  });

  test('iPhone opens on the background of the app', () {
    final file = File(
      'ios/Runner/Assets.xcassets/LaunchBack.colorset/Contents.json',
    );
    final sets = (jsonDecode(file.readAsStringSync()) as Map)['colors'] as List;
    final found = [
      for (final entry in sets.cast<Map>())
        [
          for (final part in ['red', 'green', 'blue'])
            ((entry['color'] as Map)['components'] as Map)[part]
                .toString()
                .substring(2),
        ].join(),
    ];
    expect(found, [
      hex(KitColors.light.background),
      hex(KitColors.dark.background),
    ]);
  });
}
