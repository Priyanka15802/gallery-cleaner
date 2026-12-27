import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';

import 'colors.dart';
import 'measures.dart';
import 'touch.dart';

/// One image in the review grid.
///
/// The tick is shown by a mark, a thick edge and a smaller picture, never by
/// colour alone. The mark sits on its own disc, so it is clear on any image.
class ImageTile extends StatelessWidget {
  const ImageTile({
    super.key,
    required this.image,
    required this.ticked,
    required this.semanticLabel,
    this.onTap,
    this.onHold,
    this.holdLabel,
    this.badge,
  });

  /// Fills the square. Usually an `Image` with `BoxFit.cover`.
  final Widget image;
  final bool ticked;

  /// What a screen reader says, in the person's language.
  final String semanticLabel;

  /// Changes the tick. Null for images that are kept safe.
  final VoidCallback? onTap;

  /// Opens the large view. Without [onTap], a tap does the same. With it, a
  /// small magnifier shows that there is more to see, because few people
  /// would think of holding.
  final VoidCallback? onHold;

  /// What [onHold] does, in the person's language. Screen readers list it as
  /// an action, because holding is hard to discover and to do with them.
  final String? holdLabel;

  /// A small sign in the lower corner, such as a lock or a play sign.
  final IconData? badge;

  /// What the tick's disc takes of the upper edge, with some air beside it.
  static const double tickRoom = KitSpace.s + _Disc.size + KitSpace.xs;

  static VoidCallback? _felt(VoidCallback? act, VoidCallback touch) =>
      act == null
      ? null
      : () {
          touch();
          act();
        };

  @override
  Widget build(BuildContext context) {
    final c = KitColors.of(context);
    final time = KitMotion.of(context, KitMotion.quick);
    final onTap = _felt(this.onTap, KitTouch.tick);
    final onHold = _felt(this.onHold, KitTouch.hold);
    final holdLabel = this.holdLabel;
    // Without a tick a tap opens the large view. That is no hold to feel.
    final press = onTap ?? this.onHold;
    return Semantics(
      container: true,
      image: true,
      button: press != null,
      checked: onTap == null ? null : ticked,
      // VoiceOver calls a tick "dimmed" when nothing says that it works.
      enabled: onTap == null ? null : true,
      label: semanticLabel,
      onTap: press,
      onLongPress: onHold,
      customSemanticsActions: onHold == null || holdLabel == null
          ? null
          : {CustomSemanticsAction(label: holdLabel): onHold},
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: press,
        onLongPress: onHold,
        child: AspectRatio(
          aspectRatio: 1,
          child: Stack(
            fit: StackFit.expand,
            children: [
              AnimatedContainer(
                duration: time,
                curve: KitMotion.curve,
                decoration: BoxDecoration(
                  color: ticked ? c.primary : c.surfaceMuted,
                  borderRadius: KitShape.picture,
                ),
                padding: EdgeInsets.all(ticked ? 5 : 0),
                // A photo of a paper is as white as the page around it.
                foregroundDecoration: ticked ? null : KitShape.pictureEdge(c),
                child: ClipRRect(borderRadius: KitShape.picture, child: image),
              ),
              if (onTap != null)
                Positioned(
                  top: KitSpace.s,
                  right: KitSpace.s,
                  child: _Disc(
                    time: time,
                    // White in dark mode too: a dark disc looks filled in.
                    fill: ticked ? c.primary : KitColors.light.surface,
                    edge: ticked ? c.onPrimary : KitColors.light.outline,
                    // The mark grows in and is gone at once, so a tile never
                    // looks ticked after it was unticked.
                    child: ticked
                        ? TweenAnimationBuilder<double>(
                            tween: Tween<double>(begin: 0.4, end: 1),
                            duration: time,
                            curve: KitMotion.curve,
                            builder: (_, size, mark) =>
                                Transform.scale(scale: size, child: mark),
                            child: Icon(
                              Icons.check_rounded,
                              size: 18,
                              color: c.onPrimary,
                            ),
                          )
                        : null,
                  ),
                ),
              if (onTap != null && this.onHold != null)
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: this.onHold,
                    child: const SizedBox.square(
                      dimension: KitSpace.touch,
                      child: Align(
                        alignment: Alignment.bottomRight,
                        child: Padding(
                          padding: EdgeInsets.all(KitSpace.s),
                          child: _Magnifier(),
                        ),
                      ),
                    ),
                  ),
                ),
              if (badge != null)
                Positioned(
                  left: KitSpace.s,
                  bottom: KitSpace.s,
                  child: _Disc(
                    fill: c.primarySoft,
                    edge: c.onPrimarySoft,
                    child: Icon(badge, size: 16, color: c.onPrimarySoft),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Looks different from the tick's disc, so that nobody takes it for one.
class _Magnifier extends StatelessWidget {
  const _Magnifier();

  @override
  Widget build(BuildContext context) => const DecoratedBox(
    decoration: BoxDecoration(
      color: Color(0xA6000000),
      borderRadius: KitShape.picture,
    ),
    child: SizedBox.square(
      dimension: 26,
      child: Icon(Icons.zoom_in_rounded, size: 20, color: Color(0xFFFFFFFF)),
    ),
  );
}

class _Disc extends StatelessWidget {
  const _Disc({
    required this.fill,
    required this.edge,
    this.time = Duration.zero,
    this.child,
  });

  static const double size = 26;

  final Color fill;
  final Color edge;
  final Duration time;
  final Widget? child;

  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: time,
    decoration: BoxDecoration(
      color: fill,
      shape: BoxShape.circle,
      border: Border.all(color: edge, width: 1.5),
    ),
    width: size,
    height: size,
    alignment: Alignment.center,
    child: child,
  );
}
