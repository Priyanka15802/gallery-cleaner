/// Turns text read from an image into plain words that can be compared.
///
/// The word lists and the image text go through the same steps, so the result
/// only has to be consistent. It is never shown to a person.
List<String> wordsIn(String text) {
  var plain = text.toLowerCase();
  plain = plain.replaceAllMapped(_withMark, (m) => _plainMark(m[0]!));
  plain = plain.replaceAll(_dropped, '');
  final words = <String>[
    for (final match in _word.allMatches(plain)) _plainWord(match[0]!),
  ];
  return _joinSpacedLetters(words);
}

/// Apostrophes, joiners, nukta and Latin combining marks.
final RegExp _dropped = RegExp(
  "['\u2018\u2019`\u0300-\u036f\u200b-\u200d\u2060\ufeff\u093c]",
);

/// Latin letters and digits, or Devanagari without its full stops.
final RegExp _word = RegExp('[a-z0-9|]+|[\u0900-\u0963\u0966-\u097f]+');

final RegExp _withMark = RegExp('[\u00df-\u00ff\u0958-\u095f\u1e00-\u1eff]');

const Map<String, String> _latinMarks = <String, String>{
  'à': 'a', 'á': 'a', 'â': 'a', 'ã': 'a', 'ä': 'a', 'å': 'a', //
  'è': 'e', 'é': 'e', 'ê': 'e', 'ë': 'e', //
  'ì': 'i', 'í': 'i', 'î': 'i', 'ï': 'i', //
  'ò': 'o', 'ó': 'o', 'ô': 'o', 'õ': 'o', 'ö': 'o', //
  'ù': 'u', 'ú': 'u', 'û': 'u', 'ü': 'u', 'ñ': 'n', 'ç': 'c', 'ÿ': 'y',
  // Devanagari letters that carry their own nukta.
  '\u0958': 'क', '\u0959': 'ख', '\u095a': 'ग', '\u095b': 'ज',
  '\u095c': 'ड', '\u095d': 'ढ', '\u095e': 'फ', '\u095f': 'य',
};

/// C53: a reader can put a dot or a hook on a Latin letter ("Lọrd" for
/// "Lord"). The letters of Latin Extended Additional, and their plain ones.
const String _extendedMarked =
    'ḁḃḅḇḉḋḍḏḑḓḕḗḙḛḝḟḡḣḥḧḩḫḭḯḱḳḵḷḹḻḽḿṁṃṅṇṉṋṍṏṑṓṕṗṙṛṝṟṡṣṥṧṩṫṭṯṱṳṵṷṹṻṽṿẁẃẅẇẉẋẍẏẑẓẕẖẗẘẙạảấầẩẫậắằẳẵặẹẻẽếềểễệỉịọỏốồổỗộớờởỡợụủứừửữựỳỵỷỹ';
const String _extendedPlain =
    'abbbcdddddeeeeefghhhhhiikkkllllmmmnnnnoooopprrrrsssssttttuuuuuvvwwwwwxxyzzzhtwyaaaaaaaaaaaaeeeeeeeeiioooooooooooouuuuuuuyyyy';

String _plainMark(String mark) {
  final at = _extendedMarked.indexOf(mark);
  return at >= 0 ? _extendedPlain[at] : _latinMarks[mark] ?? mark;
}

String _plainWord(String word) =>
    isDevanagari(word) ? _plainDevanagari(word) : _plainLatin(word);

bool isDevanagari(String word) => word.codeUnitAt(0) >= 0x900;

bool isNumber(String word) => !word.contains(_notDigit);
final RegExp _notDigit = RegExp('[^0-9]');

String _plainDevanagari(String word) {
  final digits = String.fromCharCodes(
    word.codeUnits.map((c) => c >= 0x966 && c <= 0x96f ? c - 0x966 + 0x30 : c),
  );
  return digits
      .replaceAll('\u0901', '\u0902')
      // हिन्दी and हिंदी, सम्बन्ध and संबंध.
      .replaceAllMapped(_nasalCluster, (m) => '\u0902');
}

final RegExp _nasalCluster = RegExp('[ङञणनम]\u094d(?=[क-ह])');

/// Text recognition mixes up 0 and o, 1, l and i, 5 and s,
/// 8 and b, 9 and g, rn and m.
String _plainLatin(String word) {
  if (isNumber(word)) return word;
  return word
      .replaceAllMapped(_longRun, (m) => m[1]! * 2)
      .replaceAll('0', 'o')
      .replaceAll(_likeI, 'i')
      .replaceAll('5', 's')
      .replaceAll('8', 'b')
      .replaceAll('9', 'g')
      .replaceAll('rn', 'm');
}

final RegExp _longRun = RegExp(r'([a-z])\1{2,}');
final RegExp _likeI = RegExp('[1l|]');

/// "G O O D" is one word on many cards.
List<String> _joinSpacedLetters(List<String> words) {
  final result = <String>[];
  var i = 0;
  while (i < words.length) {
    var end = i;
    while (end < words.length &&
        words[end].length == 1 &&
        !isDevanagari(words[end])) {
      end++;
    }
    if (end - i >= 4) {
      result.add(_plainLatin(words.sublist(i, end).join()));
      i = end;
    } else {
      result.add(words[i]);
      i++;
    }
  }
  return result;
}

/// True when both images say the same thing, numbers included. Too little text
/// proves nothing, so it gives false.
bool saysTheSame(String a, String b) {
  final first = wordsIn(a);
  final second = wordsIn(b);
  if (first.length < 3 || second.length < 3) return false;
  final firstNumbers = first.where(isNumber).toList();
  final secondNumbers = second.where(isNumber).toList();
  if (firstNumbers.join(' ') != secondNumbers.join(' ')) return false;
  final one = first.toSet();
  final two = second.toSet();
  return one.intersection(two).length >= 0.9 * one.union(two).length;
}
