import 'dart:async';

import 'package:flutter/services.dart';

/// Small vibrations, by meaning. The phone decides how each one feels, and
/// plays none when the person has turned touch vibration off. They need no
/// permission. Nothing is ever told by a vibration alone.
abstract final class KitTouch {
  /// A tick changed.
  static void tick() => unawaited(HapticFeedback.selectionClick());

  /// A hold was long enough.
  static void hold() => unawaited(HapticFeedback.mediumImpact());

  /// The phone did what the person asked.
  static void done() => unawaited(HapticFeedback.successNotification());

  /// It did not work. The screen says what happened.
  static void failed() => unawaited(HapticFeedback.errorNotification());
}
