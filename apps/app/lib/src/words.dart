import 'package:contracts/contracts.dart';
import 'package:intl/intl.dart';

import '../l10n/app_text.dart';
import 'brand.g.dart';
import 'state/year_back.dart';

/// The name of a festival, and its year.
final RegExp _festivalKey = RegExp(r'^(.+)-(\d{4})$');

/// Turns numbers and engine values into words for a person.
extension Words on AppText {
  /// The app's name, in the script of the language.
  /// Languages without a name of their own in their script use the English
  /// one, until the owner chooses how it is spelt there.
  String get appName => switch (localeName) {
    'hi' || 'mr' => Brand.nameHindi,
    _ => Brand.name,
  };

  /// Who makes the app. In Marathi as the owner writes it in Hindi, elsewhere
  /// in English letters, because nobody has chosen another spelling.
  String get ownerName => switch (localeName) {
    'hi' || 'mr' => Brand.ownerNameHindi,
    _ => Brand.ownerName,
  };

  String get tagline => switch (localeName) {
    'hi' => Brand.taglineHi,
    'mr' => Brand.taglineMr,
    'gu' => Brand.taglineGu,
    'bn' => Brand.taglineBn,
    'ta' => Brand.taglineTa,
    'te' => Brand.taglineTe,
    _ => Brand.taglineEn,
  };

  /// Grouped the Indian way: 1,00,000.
  String number(int value) =>
      NumberFormat.decimalPattern('en_IN').format(value);

  /// Uses 1 MB = 1,000,000 bytes, as phones do. A line never ends between the
  /// number and its unit.
  String size(int bytes) {
    if (bytes >= 1000000000) {
      return '${(bytes / 1000000000).toStringAsFixed(1)}\u00A0GB';
    }
    if (bytes >= 1000000) return '${number((bytes / 1000000).round())}\u00A0MB';
    return '${(bytes / 1000).ceil()}\u00A0KB';
  }

  /// What this app moved to the bin and is still there: images, videos, or
  /// both, as far as its own list knows. The count and the size are always the
  /// phone's.
  String inBin(BinState bin, int videos) {
    final count = bin.count;
    final inWords = number(count);
    final space = size(bin.bytes);
    if (videos == 0) return binHolds(count, inWords, space);
    // With fewer videos than items, at least one of them is an image.
    if (videos >= count) return binHoldsVideos(count, inWords, space);
    return binHoldsMixed(inWords, space);
  }

  String shelf(Shelf shelf) => switch (shelf) {
    Shelf.goodMorning => shelfGoodMorning,
    Shelf.copies => shelfCopies,
    Shelf.festivals => shelfFestivals,
    Shelf.birthdays => shelfBirthdays,
    Shelf.quotes => shelfQuotes,
    Shelf.devotional => shelfDevotional,
    Shelf.notSure => shelfNotSure,
    Shelf.protected => shelfProtected,
  };

  String? shelfNote(Shelf shelf) => switch (shelf) {
    Shelf.copies => copiesNote,
    Shelf.devotional => devotionalNote,
    Shelf.notSure => notSureNote,
    Shelf.protected => protectedNote,
    _ => null,
  };

  /// 23 December 2026, in the person's language and the Indian order. Whole
  /// words, because screen readers stumble over short ones. The digits are the
  /// same as everywhere else in the app, also in Marathi.
  String date(DateTime date) => (DateFormat(
    'd MMMM y',
    localeName,
  )..useNativeDigits = false).format(date);

  /// What a screen reader says about one image or video.
  String spoken(MediaItem item) {
    final day = date(item.addedAt);
    return item.isVideo ? videoFrom(day) : imageFrom(day);
  }

  /// `eid-al-fitr-2026` becomes "Eid al-Fitr 2026".
  String festival(String? key) {
    final parts = _festivalKey.firstMatch(key ?? '');
    if (parts == null) return festivalName('other');
    final name = festivalName(parts[1]!.replaceAll('-', '_'));
    return festivalGroup(name, parts[2]!);
  }

  /// 8 November, for a year that is named beside it.
  String dayOfYear(DateTime date) =>
      (DateFormat('d MMMM', localeName)..useNativeDigits = false).format(date);

  /// `diwali-2026` becomes "Diwali". Null when it has no name here.
  String? festivalOfYear(String? key) {
    final parts = _festivalKey.firstMatch(key ?? '');
    if (parts == null) return null;
    final name = festivalName(parts[1]!.replaceAll('-', '_'));
    return name == festivalName('other') ? null : name;
  }

  /// "Your 2026 in forwards", or "My" on the picture that is [mine] to share.
  String yearTitleOf(YearBack back, {bool mine = false}) {
    final year = '${back.numbers.year}';
    return switch ((mine, back.soFar)) {
      (false, false) => yearTitle(year),
      (false, true) => yearTitleSoFar(year),
      (true, false) => yearMine(year),
      (true, true) => yearMineSoFar(year),
    };
  }

  /// The sentence that a year begins with: the words before its number, the
  /// number, and the words after it.
  (String, String, String) yearSentence(YearBack back, {bool mine = false}) {
    final year = '${back.numbers.year}';
    final count = back.morningsFirst ? back.mornings : back.numbers.total;
    // Where the number stands differs between the languages.
    const place = '\n';
    final words = switch ((back.morningsFirst, mine)) {
      (true, false) => yearMornings(count, year, place),
      (true, true) => yearMorningsMine(count, year, place),
      (false, false) => yearAll(year, place),
      (false, true) => yearAllMine(year, place),
    };
    final [before, after] = words.split(place);
    return (before.trim(), number(count), after.trim());
  }

  /// Why an item is on its shelf, in the order that matters to a person. Among
  /// the screenshots, the posters or the news, that it is one says enough.
  List<String> why(
    Finding finding, {
    bool asScreenshot = false,
    bool asPoster = false,
    bool asAlike = false,
    bool asBlurred = false,
    bool asNews = false,
  }) {
    final video = finding.item.isVideo;
    return <String>[
      if (finding.isBestCopy) whyBestCopy,
      for (final guard in finding.guards)
        guardThere(guard, onPrint: asPoster || asNews),
      for (final reason in finding.reasons)
        video && reason == Reason.sameImageAgain
            ? reasonSameVideoAgain
            : this.reason(reason),
      if (asScreenshot)
        whyScreenshot
      else if (asPoster)
        whyPoster
      else if (asAlike)
        whyAlike
      else if (asBlurred)
        whyBlurred
      else if (asNews)
        whyNews
      else if (finding.shelf == Shelf.notSure ||
          finding.guards.isEmpty && finding.confidence < Finding.tickFrom)
        // The engine sees a few still pictures of a video at most, so it cannot
        // be sure about one.
        video ? whyVideoNotSure : whyNotSure,
    ];
  }

  /// Somebody on a poster or a cutting ([onPrint]) is no photo of the person's.
  String guardThere(Guard guard, {required bool onPrint}) =>
      onPrint && guard == Guard.faceInPhoto
      ? reviewPerhapsPerson
      : this.guard(guard);

  String reason(Reason reason) => switch (reason) {
    Reason.receivedOnChat => reasonReceivedOnChat,
    Reason.greetingText => reasonGreetingText,
    Reason.festivalText => reasonFestivalText,
    Reason.birthdayText => reasonBirthdayText,
    Reason.quoteText => reasonQuoteText,
    Reason.devotionalText => reasonDevotionalText,
    Reason.sameImageAgain => reasonSameImageAgain,
    Reason.designedCard => reasonDesignedCard,
    Reason.noCameraDetails => reasonNoCameraDetails,
  };

  String guard(Guard guard) => switch (guard) {
    Guard.takenWithCamera => guardTakenWithCamera,
    Guard.favourite => guardFavourite,
    Guard.faceInPhoto => guardFaceInPhoto,
    Guard.document => guardDocument,
    Guard.bill => guardBill,
    Guard.ticket => guardTicket,
    Guard.medical => guardMedical,
    Guard.keptByUser => guardKeptByUser,
  };
}
