import 'dart:io';

import 'package:contracts/contracts.dart';
import 'package:engine/src/guards/safety_facts.dart';
import 'package:engine/src/rules/decision_rules.dart';
import 'package:engine/src/rules/rule_book.dart';

const String _testdata = '../../testdata';

/// One row of `testdata/labels.csv`, by column name.
typedef GalleryImage = Map<String, String>;

/// The words and answers of the test gallery. The images themselves are there
/// only after `testdata/make_gallery.py` has drawn them.
final class TestGallery {
  TestGallery() {
    final [titles, ...rows] = <List<String>>[
      for (final line in File('$_testdata/labels.csv').readAsLinesSync())
        splitCsvLine(line),
    ];
    for (final row in rows) {
      images.add(<String, String>{
        for (final (i, title) in titles.indexed) title: row[i],
      });
    }
    for (final image in images) {
      final group = image['copy_group']!;
      if (image['best_copy'] == 'yes') _bestText[group] = image['text']!;
      if (image['copy_kind'] == 'exact') _exactGroups.add(group);
    }
  }

  final List<GalleryImage> images = <GalleryImage>[];
  final Map<String, String> _bestText = <String, String>{};
  final Set<String> _exactGroups = <String>{};

  static bool get isDrawn => Directory('$_testdata/gallery').existsSync();

  static File file(GalleryImage image) =>
      File('$_testdata/gallery/${image['path']}');

  /// [text] stands in for the words on the image, for when reading failed, and
  /// [bestText] for those on its best copy.
  ImageFacts facts(
    GalleryImage image,
    SafetyFacts safety, {
    String? text,
    String? bestText,
  }) {
    final group = image['copy_group']!;
    final isBest = image['best_copy'] == 'yes';
    return ImageFacts(
      item: MediaItem(
        id: image['path']!,
        source: MediaSource.values.byName(image['source']!),
        bytes: int.parse(image['bytes']!),
        width: int.parse(image['width']!),
        height: int.parse(image['height']!),
        addedAt: DateTime.parse(image['date']!.substring(0, 19)),
      ),
      text: text ?? image['text'],
      safety: safety,
      repeat: group.isEmpty
          ? null
          : RepeatFacts(
              group: group,
              isBest: isBest,
              sameBytes: isBest
                  ? _exactGroups.contains(group)
                  : image['copy_kind'] == 'exact',
              bestText: bestText ?? text ?? _bestText[group],
              bestWasLookedAt: true,
            ),
    );
  }
}
