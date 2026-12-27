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
  final isPicture = _isPicture(look);
  final live =
      _withoutWeather(text, isPicture: isPicture) ?? _withoutCricket(text);
  final page = live ?? text;
  if (_signs.any((sign) => sign.hasMatch(page))) return null;
  final plain = page
      .replaceAll(_statusBar, ' ')
      .replaceAll(_scores, ' $_taken ')
      .replaceAll(_year, ' ');
  // A fever, or marks: "39°", "81 (90)".
  if (live == null && (text.contains('°') || _batter.hasMatch(text))) {
    return null;
  }
  // The weather and the score are taken out, so this may be a price.
  if (live != null && _price.hasMatch(plain)) return null;
  if (_longNumber.hasMatch(plain) || _mixedCode.hasMatch(plain)) return null;

  final words = wordsIn(plain);
  final rest = List.of(words);
  var apps = live == null ? 0 : 1;
  final said = <String>{if (live != null) _live};
  for (final Match(:start, :end, :meaning) in book.findOnScreenshot(words)) {
    if (meaning.headings.contains(Heading.screenshotMatters)) return null;
    if (meaning.headings.contains(Heading.screenshotApp)) apps++;
    said.add(words.sublist(start, end).join(' '));
    rest.fillRange(start, end, _taken);
  }
  for (final (i, word) in rest.indexed) {
    if (word == _live) rest[i] = _taken;
  }
  bool isWord(String word) => !isNumber(word) && word != _taken;
  final count = words.where(isWord).length;
  final left = rest.where(isWord).length;
  // A picture on which nothing was read may hold a chat or a payment in a script
  // that the phone does not know. So something has to say what it is.
  final isKnown = said.isNotEmpty || _scores.hasMatch(page);
  // "Rain" and "final" are on a friend's photo too, with a name beside them.
  final isSure = apps >= 1 || _scores.hasMatch(page);
  final isIdle = isPicture
      ? isKnown && count <= _fewWords && left <= (isSure ? 1 : 0)
      : apps >= 1 &&
            (live != null || said.length >= 2) &&
            left * 3 <= count &&
            (live == null || left <= _fewUnknown);
  return isIdle ? rest.join(' ') : null;
}

/// [text] without what only a weather page writes: "34°", "H:36° L:27°",
/// "5 PM 23°", "Sunrise 6:12". Null when it is none.
///
/// An oven, a fever and a place on a map have degrees too. So a word about the
/// weather has to stand beside them, and none may be warmer than the weather.
/// "Snow 2° Honeymoon" is what a friend writes, a weather page says more.
String? _withoutWeather(String text, {required bool isPicture}) {
  final degrees = _degrees.allMatches(text).toList();
  if (degrees.isEmpty ||
      degrees.length < '°'.allMatches(text).length ||
      degrees.length < 2 && (isPicture || !_hasTwo(_weather, text)) ||
      _weather.allMatches(text).every((m) => _indoors.hasMatch(m[0]!))) {
    return null;
  }
  return text
      .replaceAll(_sunTimes, ' $_live ')
      .replaceAll(_airQuality, ' $_live ')
      .replaceAll(_degrees, ' ')
      .replaceAll(_weather, ' $_live ')
      .replaceFirst(RegExp(r'$'), ' $_live');
}

bool _hasTwo(RegExp words, String text) =>
    <String>{
      for (final match in words.allMatches(text)) match[0]!.toLowerCase(),
    }.length >=
    2;

/// [text] without the score of a cricket match, "187/5 (18.2 ov)", and the
/// teams. Null when there is none. Marks and blood pressure are written in a
/// similar way, so a word about cricket has to stand beside it.
String? _withoutCricket(String text) {
  if (!_innings.hasMatch(text) || !_cricket.hasMatch(text)) return null;
  return text
      .replaceAll(_wonBy, ' $_live ')
      .replaceAll(_innings, ' ')
      .replaceAll(_batter, ' ')
      .replaceAll(_teams, ' $_live ')
      .replaceFirst(RegExp(r'$'), ' $_live');
}

/// Stands for a word that such a page writes. It counts as a word that is
/// known. No list has it.
const String _live = 'zx';

/// Stands where a word was taken out, so that its neighbours do not become a
/// phrase. No list has it.
const String _taken = 'zz';

/// A photo, a film or a game fills the screen. Chats and papers are smooth,
/// also on a dark ground. [ImageLook.unknown] stands for a very long
/// screenshot, which is mostly a chat.
bool _isPicture(ImageLook look) => look.flatShare > 0 && look.flatShare < 0.5;

/// On a picture. More may be a caption or a message.
const int _fewWords = 8;

/// On a page with the weather or a score. Two names in a long forecast are two
/// cities, and more may be a message above it.
const int _fewUnknown = 3;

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

/// Up to 55 degrees, with the hour or "H:" before it.
final RegExp _degrees = RegExp(
  '(?:\\b$_d{1,2} *[ap]m *|\\b(?:now|today|tomorrow) *|\\b[HL] *[:.]? *)?'
  '(?<![$_dShort.,])[-–]?(?:[0-4०-४]?$_d|[5५][0-5०-५]) ?°(?: ?C\\b)?'
  '(?! *(?:[NSEW]\\b|$_d+[\'′]))',
  caseSensitive: false,
);

final RegExp _sunTimes = RegExp(
  '(?:\\bsunrise|\\bsunset|सूर्योदय|सूर्यास्त) *:? *$_time',
  caseSensitive: false,
);

/// A room, a fridge and a sickbed have these as well.
final RegExp _indoors = RegExp(
  'humid|नमी|तापमान|आर्द्रता',
  caseSensitive: false,
);

final RegExp _airQuality = RegExp(
  '\\b(?:aqi|air quality)\\W{0,3}$_d{1,3}\\b',
  caseSensitive: false,
);

/// Only beside degrees. Alone, "snow" is what a friend writes on a photo.
final RegExp _weather = RegExp(
  r'\b(?:(?:light|heavy|moderate|partly|mostly) )?(?:weather|forecast|feels like|'
  r'air quality|uv index|humid|humidity|sunny|cloudy|clouds|overcast|'
  r'rain|rainy|raining|drizzle|showers|thunderstorms?|snow|snowfall|haze|hazy|'
  r'fog|foggy|mist|windy|wind|precipitation|heatwave|mausam|ba+rish)\b|'
  'मौसम|बारिश|बादल|धूप|कोहरा|बर्फबारी|नमी|तापमान|'
  'हवामान|पाऊस|ढगाळ|आर्द्रता|धुके',
  caseSensitive: false,
);

/// What is left of a page may hold a price or a bill.
final RegExp _price = RegExp('$_d{3}');

/// Runs, wickets and overs: "187/5 (18.2 ov)".
final RegExp _innings = RegExp(
  '(?<![$_dShort./])$_d{1,3}/(?:10|$_d) *'
  '\\($_d{1,3}(?:\\.[0-5०-५])?(?: *ov(?:ers)?)?\\)',
  caseSensitive: false,
);

/// A batter's runs and balls: "101* (188)". Marks look the same, so this alone
/// does not say that it is cricket.
final RegExp _batter = RegExp('(?<![$_dShort./])$_d{1,3}\\*? *\\($_d{1,3}\\)');

final RegExp _cricket = RegExp(
  r'\b(?:won by|wickets?|overs|run rate|innings|stumps|powerplay|partnership|'
  r'yet to bat|scorecard)\b|विकेट|स्कोरकार्ड|ओवर',
  caseSensitive: false,
);

final RegExp _wonBy = RegExp(
  '\\bwon by $_d{1,3} (?:runs?|wickets?)\\b|\\blast wicket\\b|'
  '\\b(?:innings|stumps|powerplay|partnership)\\b|'
  '$_d{1,3} (?:रन|विकेट) से (?:जीता|जीती|जीत)',
  caseSensitive: false,
);

/// The countries that play test matches, and the teams of the IPL.
final RegExp _teams = RegExp(
  r'\b(?:india|australia|england|pakistan|new zealand|south africa|sri lanka|'
  r'bangladesh|west indies|afghanistan|ireland|zimbabwe|'
  r'ind|aus|eng|pak|nz|sa|sl|ban|wi|afg|ire|zim|'
  r'chennai super kings|mumbai indians|royal challengers|kolkata knight riders|'
  r'rajasthan royals|sunrisers hyderabad|delhi capitals|punjab kings|'
  r'gujarat titans|lucknow super giants|csk|mi|rcb|kkr|rr|srh|dc|pbks|gt|lsg)\b|'
  'भारत|ऑस्ट्रेलिया|इंग्लैंड|पाकिस्तान|श्रीलंका|बांग्लादेश',
  caseSensitive: false,
);
