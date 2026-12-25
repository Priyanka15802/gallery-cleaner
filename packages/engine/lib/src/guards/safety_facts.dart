import 'package:contracts/contracts.dart';

import 'image_look.dart';
import 'safety_messages.g.dart';

/// What is known about an image besides its words. `DecisionRules` turns it
/// into guards.
final class SafetyFacts {
  const SafetyFacts({
    this.guards = const <Guard>[],
    this.hasCameraDetails,
    this.faces = const <FaceBox>[],
    this.look = ImageLook.unknown,
    this.hasUnreadWords = false,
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

  /// True when the image is kept safe whatever its words say: a photo from a
  /// camera, or of people. Reading them would cost time and change nothing.
  bool get isSafeWithoutWords =>
      hasCameraDetails == true ||
      (faces.isNotEmpty && !(look.isSmooth && facesCouldBeOnCard));

  /// True when the faces are few and small, as on a card. A large face is
  /// someone's portrait, and many faces are a group of people the person may
  /// know, even if there are words across it.
  bool get facesCouldBeOnCard =>
      faces.length <= 2 && faces.every((f) => f.right - f.left <= 0.25);
}
