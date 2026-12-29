import 'package:contracts/contracts.dart';

import 'image_look.dart';
import 'safety_messages.g.dart';

/// What the second, careful look for people found.
final class CloserLook {
  const CloserLook({this.faces = const <FaceBox>[], this.showsPerson = false});

  final List<FaceBox> faces;

  /// A whole person or an upper body, with or without a face.
  final bool showsPerson;
}

/// What is known about an image besides its words. `DecisionRules` turns it
/// into guards.
final class SafetyFacts {
  const SafetyFacts({
    this.guards = const <Guard>[],
    this.hasCameraDetails,
    this.faces = const <FaceBox>[],
    this.look = ImageLook.unknown,
    this.hasUnreadWords = false,
    this.seesUnreadWriting = false,
    this.showsPerson = false,
    this.lookedTwice = false,
    this.looksDesignedAround = false,
  });

  /// Turns the phone's answer into facts. [keptByPerson] is our own memory of
  /// their Keep.
  factory SafetyFacts.fromPhone(SafetyRow row, {required bool keptByPerson}) =>
      SafetyFacts(
        guards: <Guard>[
          if (row.isFavourite) Guard.favourite,
          if (keptByPerson) Guard.keptByUser,
        ],
        hasCameraDetails:
            _isWritten(row.cameraMake) ||
            _isWritten(row.cameraModel) ||
            row.hasExposure,
        faces: row.faces,
        look: ImageLook.fromRgba(
          row.previewRgba,
          width: row.previewWidth,
          height: row.previewHeight,
        ),
      );

  static bool _isWritten(String? detail) =>
      detail != null && detail.trim().isNotEmpty;

  /// Guards that need no judgement, such as a favourite.
  final List<Guard> guards;

  /// Whether the file says which camera took it. Null when not known.
  final bool? hasCameraDetails;

  final List<FaceBox> faces;
  final ImageLook look;

  /// There may be writing on it that the phone could not read. It can say anything:
  /// a name, a prayer, an amount.
  final bool hasUnreadWords;

  /// Writing was seen on it that the phone could not read, such as Tamil. On
  /// Android only this is known, and it is no reason against a tick, because the
  /// reader also stumbles over fancy letters. Old screenshots need it.
  final bool seesUnreadWriting;

  /// Somebody is on it, but no face was found: from behind, or far away.
  final bool showsPerson;

  /// C48: something looks designed around whoever is on it: smooth bands of
  /// colour, a frame or a ribbon along the edges, as on a poster that a shop
  /// or a neighbour sends. With a face, its words are read then, although the
  /// face would keep it safe without them (`scan/designed_around.dart`).
  final bool looksDesignedAround;

  /// The second, careful look for people has been done as well. The first one
  /// is quick and misses some. Nothing is ticked before this.
  final bool lookedTwice;

  /// Whoever it is, only the person can say whether they matter. So such an
  /// image is never ticked, whatever its words say.
  bool get hasPeople => faces.isNotEmpty || showsPerson;

  /// The same facts after the second look.
  SafetyFacts after(CloserLook look) => SafetyFacts(
    guards: guards,
    hasCameraDetails: hasCameraDetails,
    // It may miss what the first look saw.
    faces: look.faces.isEmpty ? faces : look.faces,
    look: this.look,
    hasUnreadWords: hasUnreadWords,
    seesUnreadWriting: seesUnreadWriting,
    showsPerson: showsPerson || look.showsPerson,
    lookedTwice: true,
    looksDesignedAround: looksDesignedAround,
  );

  /// The same facts when another copy of this picture shows somebody.
  SafetyFacts withPerson() => SafetyFacts(
    guards: guards,
    hasCameraDetails: hasCameraDetails,
    faces: faces,
    look: look,
    hasUnreadWords: hasUnreadWords,
    seesUnreadWriting: seesUnreadWriting,
    showsPerson: true,
    lookedTwice: lookedTwice,
    looksDesignedAround: looksDesignedAround,
  );

  /// The same facts when words were found that could not be read.
  SafetyFacts withUnreadWriting() => SafetyFacts(
    guards: guards,
    hasCameraDetails: hasCameraDetails,
    faces: faces,
    look: look,
    hasUnreadWords: hasUnreadWords,
    seesUnreadWriting: true,
    showsPerson: showsPerson,
    lookedTwice: lookedTwice,
    looksDesignedAround: looksDesignedAround,
  );

  /// True when the image is kept safe whatever its words say: a photo from a
  /// camera, or of people. Reading them would cost time and change nothing.
  bool get isSafeWithoutWords =>
      hasCameraDetails == true ||
      (faces.isNotEmpty && !(look.isSmooth && facesCouldBeOnCard));

  /// True when the faces are few and small, as on a card. The image then goes
  /// to Take a look instead of Kept safe, and is not ticked either. A large face is
  /// someone's portrait, and many faces are a group of people the person may
  /// know, even if there are words across it.
  bool get facesCouldBeOnCard =>
      faces.length <= 2 && faces.every((f) => f.right - f.left <= 0.25);
}
