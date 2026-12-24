import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';

import 'colors.dart';
import 'measures.dart';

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

  /// Opens the large view. Without [onTap], a tap does the same.
  final VoidCallback? onHold;

  /// What [onHold] does, in the person's language. Screen readers list it as
  /// an action, because holding is hard to discover and to do with them.
  final String? holdLabel;

  /// A small sign in the lower corner, such as a lock or a play sign.
  final IconData? badge;

  @override
  Widget build(BuildContext context) {
    final c = KitColors.of(context);
    final time = KitMotion.of(context, KitMotion.quick);
    final onTap = this.onTap;
    final onHold = this.onHold;
    final holdLabel = this.holdLabel;
    final press = onTap ?? onHold;
    return Semantics(
      container: true,
      image: true,
      button: press != null,
      checked: onTap == null ? null : ticked,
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
                child: ClipRRect(borderRadius: KitShape.picture, child: image),
              ),
              if (onTap != null)
                Positioned(
                  top: KitSpace.s,
                  right: KitSpace.s,
                  child: _Disc(
                    fill: ticked ? c.primary : c.surface,
                    edge: ticked ? c.onPrimary : c.outline,
                    child: ticked
                        ? Icon(
                            Icons.check_rounded,
                            size: 18,
                            color: c.onPrimary,
                          )
                        : null,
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

class _Disc extends StatelessWidget {
  const _Disc({required this.fill, required this.edge, this.child});

  final Color fill;
  final Color edge;
  final Widget? child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: fill,
      shape: BoxShape.circle,
      border: Border.all(color: edge, width: 1.5),
    ),
    child: SizedBox.square(dimension: 26, child: Center(child: child)),
  );
}
