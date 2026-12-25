import 'dart:async';

import 'package:contracts/contracts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../l10n/app_text.dart';
import '../app_scope.dart';
import '../routes.dart';
import '../state/app_settings.dart';
import '../widgets/page_body.dart';
import '../words.dart';

/// One line and one button.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({this.erased = false, super.key});

  /// The person has just erased this app's data.
  final bool erased;

  Future<void> _start(BuildContext context) async {
    final access = await AppScope.of(context).engine.access();
    if (!context.mounted) return;
    final canRead =
        access == PhotoAccess.full || access == PhotoAccess.selectedOnly;
    unawaited(
      Navigator.of(context)
          .pushReplacementNamed(canRead ? Routes.shelves : Routes.permission),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final colors = KitColors.of(context);
    return Scaffold(
      appBar: AppBar(
        actions: <Widget>[
          // Very large letters shrink a little rather than leave the screen.
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                children: <Widget>[
                  for (final MapEntry(key: code, value: name)
                      in languages.entries)
                    if (code != text.localeName)
                      // Said in its own language, or it could not be
                      // understood.
                      Semantics(
                        localeForSubtree: Locale(code),
                        container: true,
                        child: TextButton(
                          onPressed: () =>
                              AppScope.of(context).settings.locale = Locale(
                                code,
                              ),
                          child: Text(name),
                        ),
                      ),
                ],
              ),
            ),
          ),
          const SizedBox(width: KitSpace.s),
        ],
      ),
      body: PageBody(
        actions: <Widget>[
          if (erased)
            Semantics(
              liveRegion: true,
              child: Text(
                text.eraseDone,
                textAlign: TextAlign.center,
                style: KitType.body.copyWith(color: colors.textMuted),
              ),
            ),
          KitButton(
            label: text.welcomeButton,
            onPressed: () => _start(context),
          ),
        ],
        children: <Widget>[
          // Large text needs the room more than a drawing does.
          if (!KitType.isLarge(context)) ...<Widget>[
            const Align(
              alignment: AlignmentDirectional.centerStart,
              child: _GallerySketch(),
            ),
            const SizedBox(height: KitSpace.s),
          ],
          Text(
            text.appName,
            style: KitType.label.copyWith(color: colors.primary),
          ),
          Semantics(
            header: true,
            child: Text(text.welcomeLine, style: KitType.title),
          ),
        ],
      ),
    );
  }
}

/// A small gallery in which the written cards step back and the photos stay.
/// Decoration only: it has no words, so screen readers skip it.
class _GallerySketch extends StatelessWidget {
  const _GallerySketch();

  static const int _columns = 4;

  /// The places of the photos. All others are cards.
  static const Set<int> _photos = <int>{1, 4, 7};

  @override
  Widget build(BuildContext context) {
    final time = KitMotion.of(context, KitMotion.arrive * 2);
    // Small enough that the button stays in sight on a small phone.
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 280),
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 1, end: 0.35),
        duration: time,
        curve: KitMotion.curve,
        builder: (context, cards, _) => Column(
          spacing: KitSpace.s,
          children: <Widget>[
            for (var row = 0; row < 2; row++)
              Row(
                spacing: KitSpace.s,
                children: <Widget>[
                  for (var i = row * _columns; i < (row + 1) * _columns; i++)
                    Expanded(
                      child: _photos.contains(i)
                          ? const _SketchTile(photo: true)
                          : Opacity(
                              opacity: cards,
                              child: const _SketchTile(photo: false),
                            ),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _SketchTile extends StatelessWidget {
  const _SketchTile({required this.photo});

  final bool photo;

  @override
  Widget build(BuildContext context) {
    final colors = KitColors.of(context);
    Widget line(double width) => FractionallySizedBox(
      widthFactor: width,
      child: Container(
        height: 4,
        margin: const EdgeInsets.symmetric(vertical: 3),
        decoration: BoxDecoration(
          color: colors.outline,
          borderRadius: KitShape.picture,
        ),
      ),
    );
    return AspectRatio(
      aspectRatio: 1,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: photo ? colors.primary : colors.surfaceMuted,
          borderRadius: KitShape.picture,
        ),
        child: photo
            ? Icon(Icons.landscape_rounded, size: 32, color: colors.onPrimary)
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[line(0.6), line(0.4)],
              ),
      ),
    );
  }
}
