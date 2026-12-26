import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../l10n/app_text.dart';
import '../app_scope.dart';
import '../state/kept_photo.dart';

/// "You kept this one": one of the person's own photos, and beside it both
/// ways out, because an old photo can also hurt.
///
/// Its size never changes, also not when the photo goes, so nothing below it
/// moves under the finger.
class KeptPhotoCard extends StatefulWidget {
  const KeptPhotoCard(this.photo, {super.key});

  /// The first one to show.
  final KeptPhoto photo;

  @override
  State<KeptPhotoCard> createState() => _KeptPhotoCardState();
}

class _KeptPhotoCardState extends State<KeptPhotoCard> {
  late final KeptPhotoController _kept = AppScope.of(context).keptPhoto;
  late KeptPhoto _photo = widget.photo;

  /// The photo was sent away, and the next one is not here yet.
  bool _waiting = false;
  bool _noMore = false;
  bool _off = false;

  @override
  void initState() {
    super.initState();
    unawaited(_kept.shown(_photo));
  }

  Future<void> _notThis() async {
    // The photo goes at once, not when the next one is found.
    setState(() => _waiting = true);
    final next = await _kept.another(_photo);
    if (!mounted || _off) return;
    setState(() {
      _waiting = false;
      if (next == null) {
        _noMore = true;
      } else {
        _photo = next;
      }
    });
    if (next != null) unawaited(_kept.shown(next));
  }

  void _never() {
    setState(() => _off = true);
    unawaited(_kept.choose(on: false));
  }

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final colors = KitColors.of(context);
    final gone = _off || _noMore;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: KitShape.card,
        border: Border.all(color: colors.outlineSoft),
      ),
      child: Stack(
        children: <Widget>[
          Visibility(
            visible: !gone,
            maintainSize: true,
            maintainAnimation: true,
            maintainState: true,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                KitSpace.s,
                KitSpace.s,
                KitSpace.s,
                KitSpace.xs,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  _Picture(gone || _waiting ? null : _photo),
                  const SizedBox(height: KitSpace.xs),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: KitSpace.xs,
                    ),
                    child: _words(text, colors),
                  ),
                ],
              ),
            ),
          ),
          if (gone)
            Positioned.fill(
              child: Padding(
                padding: const EdgeInsets.all(KitSpace.m),
                child: Center(
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      _off ? text.keptOffNow : text.keptNoMore,
                      textAlign: TextAlign.center,
                      style: KitType.body.copyWith(color: colors.textMuted),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _words(AppText text, KitColors colors) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: <Widget>[
      // Side by side where both fit, or one under the other.
      SizedBox(
        width: double.infinity,
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: KitSpace.s,
          children: <Widget>[
            Visibility(
              visible: !_waiting,
              maintainSize: true,
              maintainAnimation: true,
              maintainState: true,
              child: MergeSemantics(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(text.keptTitle, style: KitType.label),
                    Text(
                      text.keptWeek('${_photo.year}'),
                      style: KitType.small.copyWith(color: colors.textMuted),
                    ),
                  ],
                ),
              ),
            ),
            KitButton(
              label: text.keptNotThis,
              kind: KitButtonKind.quiet,
              wide: false,
              low: true,
              onPressed: _waiting ? null : _notThis,
            ),
          ],
        ),
      ),
      KitButton(
        label: text.keptOff,
        icon: Icons.visibility_off_outlined,
        // Its lines start beside the icon.
        room: <String>[text.keptOff],
        kind: KitButtonKind.quiet,
        wide: false,
        low: true,
        onPressed: _never,
      ),
    ],
  );
}

/// All of the photo, upright or lying, in a frame that is always the same.
class _Picture extends StatelessWidget {
  const _Picture(this.photo);

  final KeptPhoto? photo;

  static Widget _nothing(BuildContext _, Object _, StackTrace? _) =>
      const SizedBox.shrink();

  @override
  Widget build(BuildContext context) {
    final photo = this.photo;
    return Container(
      // Small enough that both ways out are in sight on a phone.
      height: math.max(140, MediaQuery.sizeOf(context).height * 0.26),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: KitColors.of(context).surfaceMuted,
        borderRadius: KitShape.picture,
      ),
      child: photo == null
          ? null
          : KitArrive(
              key: ValueKey<String>(photo.id),
              // The words below say what it is.
              child: ExcludeSemantics(
                child: Stack(
                  fit: StackFit.expand,
                  children: <Widget>[
                    // Beside an upright photo, its own colours. So few pixels
                    // are blurred without any work for the phone.
                    Image.memory(
                      photo.picture,
                      cacheWidth: 8,
                      fit: BoxFit.cover,
                      filterQuality: FilterQuality.medium,
                      opacity: const AlwaysStoppedAnimation<double>(0.4),
                      errorBuilder: _nothing,
                    ),
                    Image.memory(
                      photo.picture,
                      fit: BoxFit.contain,
                      filterQuality: FilterQuality.medium,
                      errorBuilder: _nothing,
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
