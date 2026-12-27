import '../guards/image_look.dart';
import 'normalise.dart';
import 'rule_book.dart';

/// What a screenshot says, once everything is taken out that only apps, games
/// and news pages write. Null when something on it may matter later, or when
/// nothing shows that it does not.
///
/// No list of what matters is ever complete. So it is not enough that nothing
/// speaks against it: either the page is full of what only such apps write, or
/// it is a picture with hardly a word on it, and one that only apps write.
/// Everything else is in doubt. The
/// caller still has to look for papers and messages in the words that are left.
String? restOfIdleScreenshot(RuleBook book, String text, ImageLook look) {
  if (_signs.any((sign) => sign.hasMatch(text))) return null;
  final plain = text
      .replaceAll(_statusBar, ' ')
      .replaceAll(_scores, ' $_taken ')
      .replaceAll(_year, ' ');
  if (_longNumber.hasMatch(plain) || _mixedCode.hasMatch(plain)) return null;

  final words = wordsIn(plain);
  final rest = List.of(words);
  var apps = 0;
  final said = <String>{};
  for (final Match(:start, :end, :meaning) in book.findOnScreenshot(words)) {
    if (meaning.headings.contains(Heading.screenshotMatters)) return null;
    if (meaning.headings.contains(Heading.screenshotApp)) apps++;
    said.add(words.sublist(start, end).join(' '));
    rest.fillRange(start, end, _taken);
  }
  bool isWord(String word) => !isNumber(word) && word != _taken;
  final count = words.where(isWord).length;
  final left = rest.where(isWord).length;
  // A picture on which nothing was read may hold a chat or a payment in a script
  // that the phone does not know. So something has to say what it is.
  final isKnown = said.isNotEmpty || _scores.hasMatch(text);
  final isIdle = _isPicture(look)
      ? isKnown && count <= _fewWords && left <= 1
      : apps >= 1 && said.length >= 2 && left * 3 <= count;
  return isIdle ? rest.join(' ') : null;
}

/// Stands where a word was taken out, so that its neighbours do not become a
/// phrase. No list has it.
const String _taken = 'zz';

/// A photo, a film or a game fills the screen. Chats and papers are smooth,
/// also on a dark ground. [ImageLook.unknown] stands for a very long
/// screenshot, which is mostly a chat.
bool _isPicture(ImageLook look) => look.flatShare > 0 && look.flatShare < 0.5;

/// On a picture. More may be a caption or a message.
const int _fewWords = 8;

/// Digits as they are read, in either script.
const String _d = '[0-9०-९]';

final List<RegExp> _signs = <RegExp>[
  RegExp('[₹\$€£]|\\brs\\b|\\binr\\b', caseSensitive: false),
  // Mail and payment addresses, and links to a meeting or a document.
  RegExp(r'\w@\w|https?:|www\.', caseSensitive: false),
  // Phone numbers, and codes in groups: "482 913", "98200 11223".
  RegExp('(?<![$_dShort,.])$_d{3,5}[ -]$_d{3,5}(?![$_dShort,.])'),
  // A day: "14 March", "Jan 3", "12/06/26".
  RegExp(
    '$_d{1,2}(?:st|nd|rd|th)? *(?:$_months)|(?:$_months)[a-z]* +$_d{1,2}(?!$_d)',
    caseSensitive: false,
  ),
  RegExp('(?<!$_d)$_d{1,2}([/.-])$_d{1,2}\\1$_d{2,4}(?!$_d)'),
  // Two times of day. One is that of the phone itself.
  RegExp('$_time.*$_time', caseSensitive: false, dotAll: true),
  // "8 pm": the phone itself never leaves out the minutes.
  RegExp(
    '(?<![:.$_dShort])$_d{1,2} *(?:am|pm|a\\.m|p\\.m|o.?clock)\\b',
    caseSensitive: false,
  ),
];

const String _dShort = '0-9०-९';
const String _months =
    r'\bjan|\bfeb|\bmar(?:ch)?\b|\bapr|\bmay\b|\bjun|\bjul|\baug|\bsep|\boct|'
    r'\bnov|\bdec|जनवरी|फरवरी|मार्च|अप्रैल|मई|जून|जुलाई|अगस्त|सितंबर|'
    'अक्टूबर|नवंबर|दिसंबर';
const String _time = '(?<!$_d)$_d{1,2}[:.]$_d{2}(?!$_d)(?: *[ap]\\.?m)?';

/// "5G", "LTE", "VoLTE", "81%".
final RegExp _statusBar = RegExp(
  '\\b(?:[2-5]G|4G\\+|LTE|VoLTE)\\b|$_d{1,3} *%',
);

/// Large numbers that games and videos show off with.
final RegExp _scores = RegExp(
  '\\b(?:score|best|points|coins|rank|level|xp|steps|followers|following|'
  'views|likes|comments|votes|posts)\\W{0,3}[#$_dShort][$_dShort,.]*[km]?\\b|'
  '\\b$_d[$_dShort,.]*[km]?\\+? *(?:views|likes|comments|votes|coins|points|'
  'xp|steps|followers|following|subscribers|downloads|songs|posts)\\b',
  caseSensitive: false,
);

final RegExp _year = RegExp(r'\b(?:19|20)[0-9]{2}\b');

/// A code, an order, a policy, an account.
final RegExp _longNumber = RegExp('$_d{4}');

/// "6E204", "AX7Q", "DL3C": capital letters and digits in one.
final RegExp _mixedCode = RegExp(
  r'\b(?=[A-Z0-9]*[A-Z])(?=[A-Z0-9]*[0-9])[A-Z0-9]{4,}\b',
);
