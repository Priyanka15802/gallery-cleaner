// Fills the name and the prices into the store texts. store/make.sh runs it:
//   dart run tool/store_texts.dart
import 'dart:convert';
import 'dart:io';

const String storeFolder = '../../store';
const String _words = '$storeFolder/words';

/// Language code to the folder it gets in store/ready.
const Map<String, String> storeLanguages = <String, String>{
  'en': 'english',
  'hi': 'hindi',
  'mr': 'marathi',
};

/// The screenshots, in the order in which a store shows them. The first two say
/// what the app does. The third is the reason why many people install a gallery
/// app (B79). Then comes what other cleaners do not show: the reasons, and what
/// is set aside.
const List<String> storeScreens = <String>[
  'shelves',
  'review',
  'alike',
  'why',
  'safe',
  'confirm',
  'private',
];

/// How long a text may be. The stores count letters, vowel signs included.
const Map<String, int> _longest = <String, int>{
  'google/title.txt': 30,
  'google/short_description.txt': 80,
  'google/full_description.txt': 4000,
  // Empty between an upload and the first change after it.
  'google/release_notes.txt': 500,
  'google/pro_title.txt': 55,
  'google/pro_description.txt': 200,
  'apple/name.txt': 30,
  'apple/subtitle.txt': 30,
  'apple/promotional_text.txt': 170,
  'apple/description.txt': 4000,
  // One help page of Apple says bytes. Its search guide says characters, and
  // a Thai list of 100 characters, over 200 bytes, was accepted:
  // https://developer.apple.com/forums/thread/705360
  'apple/keywords.txt': 100,
  'apple/pro_name.txt': 30,
  'apple/pro_description.txt': 45,
};

/// Apple counts these in bytes, and a Hindi or Marathi letter has three.
const Map<String, int> _mostBytes = <String, int>{
  'forms/notes_for_apple.txt': 4000,
};

const int _longestPictureDescription = 140;

Map<String, dynamic> _json(String path) =>
    jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;

/// What stands for each `{mark}` in store/words.
Map<String, String> _marks() {
  Map<String, String> texts(Map<String, dynamic> from) => <String, String>{
    for (final entry in from.entries) entry.key: '${entry.value}',
  };
  final marks = <String, String>{
    ...texts(_json('../../brand/brand.json')),
    ...texts(_json('$_words/shared.json')),
    // The same sentence as in the app.
    'photoSentenceEn': _json('lib/l10n/app_en.arb')['permissionWhy'] as String,
    'photoSentenceHi': _json('lib/l10n/app_hi.arb')['permissionWhy'] as String,
    'photoSentenceMr': _json('lib/l10n/app_mr.arb')['permissionWhy'] as String,
  };
  if (marks['supportEmail']!.isEmpty) {
    marks['supportEmail'] = 'not filled in yet';
  }
  return marks;
}

String _fill(String text, Map<String, String> marks) => text.replaceAllMapped(
  RegExp(r'\{(\w+)\}'),
  (match) =>
      marks[match[1]] ??
      (throw FormatException('Nothing is known for ${match[0]}')),
);

/// Caption and description of one picture, by the names in pictures.json.
typedef PictureWords = ({String caption, String alt});

Map<String, PictureWords> pictureWords(String language) {
  final marks = _marks();
  return <String, PictureWords>{
    for (final entry in _json('$_words/$language/pictures.json').entries)
      entry.key: (
        caption: _fill((entry.value as Map)['caption'] as String, marks),
        alt: _fill((entry.value as Map)['alt'] as String, marks),
      ),
  };
}

/// The lines beside the phone in the film, by the names in film.json.
Map<String, String> filmWords(String language) => <String, String>{
  for (final entry in _json('$_words/$language/film.json').entries)
    entry.key: entry.value as String,
};

/// The name of a screenshot file, such as `1_shelves.png`.
String screenshotName(String screen) =>
    '${storeScreens.indexOf(screen) + 1}_$screen.png';

/// Path to content, for every text in store/ready.
Map<String, String> storeTexts() {
  final marks = _marks();
  final result = <String, String>{};
  void add(String from, String to) => result['$storeFolder/ready/$to'] = _fill(
    File('$_words/$from').readAsStringSync(),
    marks,
  );

  for (final MapEntry(key: code, value: folder) in storeLanguages.entries) {
    for (final (from, to) in const <(String, String)>[
      ('google', 'google_play'),
      ('apple', 'app_store'),
    ]) {
      for (final file in _namesIn('$_words/$code/$from')) {
        add('$code/$from/$file', '$to/$folder/$file');
      }
    }
    final words = pictureWords(code);
    result['$storeFolder/ready/google_play/$folder/picture_descriptions.txt'] =
        <String>[
          'feature_graphic.png\n${words['feature']!.alt}\n',
          for (final screen in storeScreens)
            '${screenshotName(screen)}\n${words[screen]!.alt}\n',
        ].join('\n');
  }
  for (final file in _namesIn('$_words/forms')) {
    add('forms/$file', 'forms/$file');
  }
  return result;
}

List<String> _namesIn(String folder) => <String>[
  for (final file in Directory(folder).listSync().whereType<File>())
    file.uri.pathSegments.last,
]..sort();

/// Everything a store would refuse, in words.
List<String> storeProblems() {
  final problems = <String>[];
  for (final MapEntry(key: path, value: text) in storeTexts().entries) {
    final length = text.trimRight().runes.length;
    for (final MapEntry(key: end, value: most) in _longest.entries) {
      if (_isFile(path, end) && length > most) {
        problems.add('$path has $length letters. The store takes $most.');
      }
    }
    final bytes = utf8.encode(text.trimRight()).length;
    for (final MapEntry(key: end, value: most) in _mostBytes.entries) {
      if (_isFile(path, end) && bytes > most) {
        problems.add('$path has $bytes bytes. The store takes $most.');
      }
    }
  }
  for (final code in storeLanguages.keys) {
    final words = pictureWords(code);
    for (final name in <String>[...storeScreens, 'feature']) {
      final alt = words[name]?.alt;
      if (alt == null) {
        problems.add('$code has no words for the picture "$name".');
      } else if (alt.runes.length > _longestPictureDescription) {
        problems.add(
          'The description of "$name" in $code has ${alt.runes.length} '
          'letters. The store takes $_longestPictureDescription.',
        );
      }
    }
  }
  return problems;
}

/// [end] names the store and the file, without the language between them.
bool _isFile(String path, String end) {
  final [part, file] = end.split('/');
  final folder = switch (part) {
    'google' => '/google_play/',
    'apple' => '/app_store/',
    _ => '/$part/',
  };
  return path.contains(folder) && path.endsWith('/$file');
}

void main() {
  final problems = storeProblems();
  if (problems.isNotEmpty) {
    stderr.writeln(problems.join('\n'));
    exitCode = 1;
    return;
  }
  for (final MapEntry(key: path, value: text) in storeTexts().entries) {
    File(path)
      ..createSync(recursive: true)
      ..writeAsStringSync(text);
  }
  stdout.writeln('Wrote the texts in store/ready');
}
