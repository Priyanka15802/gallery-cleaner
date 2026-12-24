import 'package:contracts/contracts.dart';
import 'package:intl/intl.dart';

import '../l10n/app_text.dart';

/// Turns numbers and engine values into words for a person.
extension Words on AppText {
  /// Grouped the Indian way: 1,00,000.
  String number(int value) =>
      NumberFormat.decimalPattern('en_IN').format(value);

  /// Uses 1 MB = 1,000,000 bytes, as phones do.
  String size(int bytes) {
    if (bytes >= 1000000000) {
      return '${(bytes / 1000000000).toStringAsFixed(1)} GB';
    }
    if (bytes >= 1000000) return '${number((bytes / 1000000).round())} MB';
    return '${(bytes / 1000).ceil()} KB';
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

/// Shelves that only Pro can clear. Everyone can look inside.
const Set<Shelf> proShelves = <Shelf>{
  Shelf.festivals,
  Shelf.birthdays,
  Shelf.quotes,
  Shelf.devotional,
};
