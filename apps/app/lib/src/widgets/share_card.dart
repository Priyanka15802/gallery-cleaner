import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../l10n/app_text.dart';
import '../words.dart';

/// Shows the card with [count] on it, and a button that opens the phone's own
/// share sheet.
Future<void> showShareCard(BuildContext context, int count) {
  final text = AppText.of(context);
  final words = '${text.number(count)} ${text.shareLine(count)}';
  return showPicture(
    context,
    message: text.shareWhat,
    spoken: '$words. ${text.appName}. ${text.tagline}',
    picture: ShareCard(count),
  );
}

/// Shows a [picture] of [ShareCard.size] before it is shared, with [message]
/// about what is on it. A screen reader says [spoken] for it.
Future<void> showPicture(
  BuildContext context, {
  required String message,
  required String spoken,
  required Widget picture,
}) => showKitSheet<void>(
  context,
  title: AppText.of(context).shareTitle,
  message: message,
  child: _ShareCardPanel(picture: picture, spoken: spoken),
);

class _ShareCardPanel extends StatefulWidget {
  const _ShareCardPanel({required this.picture, required this.spoken});

  final Widget picture;
  final String spoken;

  @override
  State<_ShareCardPanel> createState() => _ShareCardPanelState();
}

class _ShareCardPanelState extends State<_ShareCardPanel> {
  final GlobalKey _card = GlobalKey();
  final GlobalKey _button = GlobalKey();
  bool _busy = false;
  bool _failed = false;

  Future<void> _share() async {
    setState(() {
      _busy = true;
      _failed = false;
    });
    // In the app's own temporary folder, where no gallery looks. It is
    // deleted as soon as the share sheet is done with it.
    final file = File('${Directory.systemTemp.path}/share_card.png');
    var failed = false;
    try {
      await precacheImage(const AssetImage(ShareCard.icon), context);
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;
      await file.writeAsBytes(await _picture(), flush: true);
      await SharePlus.instance.share(
        ShareParams(
          files: <XFile>[XFile(file.path, mimeType: 'image/png')],
          // "Save Image" would put one more card into the gallery, and the
          // iPhone app does not ask for permission to add photos.
          excludedCupertinoActivities: const <CupertinoActivityType>[
            CupertinoActivityType.saveToCameraRoll,
          ],
          sharePositionOrigin: _placeOfButton(),
        ),
      );
    } on Exception {
      failed = true;
    } finally {
      await _delete(file);
    }
    if (!mounted) return;
    if (failed) KitTouch.failed();
    setState(() {
      _busy = false;
      _failed = failed;
    });
  }

  Future<List<int>> _picture() async {
    final card =
        _card.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await card.toImage(pixelRatio: ShareCard.pixelRatio);
    try {
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      return png!.buffer.asUint8List();
    } finally {
      image.dispose();
    }
  }

  /// An iPad points at the button that opened the share sheet.
  Rect? _placeOfButton() {
    final box = _button.currentContext?.findRenderObject() as RenderBox?;
    return box == null ? null : box.localToGlobal(Offset.zero) & box.size;
  }

  static Future<void> _delete(File file) async {
    try {
      await file.delete();
    } on FileSystemException {
      // It was never written, or the phone has already cleaned up.
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: KitSpace.m,
      children: <Widget>[
        Semantics(
          image: true,
          label: text.shareSpoken(widget.spoken),
          excludeSemantics: true,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 260),
              child: ClipRRect(
                borderRadius: KitShape.card,
                child: FittedBox(
                  child: RepaintBoundary(key: _card, child: widget.picture),
                ),
              ),
            ),
          ),
        ),
        if (_failed)
          Semantics(
            liveRegion: true,
            child: Text(
              text.shareFailed,
              textAlign: TextAlign.center,
              style: KitType.body,
            ),
          ),
        KitButton(
          key: _button,
          label: text.shareNow,
          icon: Icons.share_rounded,
          busy: _busy,
          onPressed: _share,
        ),
      ],
    );
  }
}

/// The picture that is shared: how many images left the gallery, and the app's
/// name. It never shows a photo. It looks the same on every phone, whatever
/// text size or dark mode the person uses.
class ShareCard extends StatelessWidget {
  const ShareCard(this.count, {super.key});

  static const String icon = 'assets/icon.png';

  /// Four to five, which chats show without cutting.
  static const Size size = Size(360, 450);

  /// Makes a picture of 1080 by 1350 pixels.
  static const double pixelRatio = 3;

  final int count;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    const colors = KitColors.light;
    // The same picture for everyone, however large or bold their letters are.
    return MediaQuery(
      data: MediaQuery.of(context)
          .copyWith(textScaler: TextScaler.noScaling, boldText: false),
      child: Container(
        width: size.width,
        height: size.height,
        color: colors.primary,
        padding: const EdgeInsets.all(KitSpace.xl),
        child: DefaultTextStyle(
          style: KitType.heading.copyWith(color: colors.onPrimary),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                spacing: KitSpace.m,
                children: <Widget>[
                  ClipRRect(
                    borderRadius: KitShape.card,
                    child: Image.asset(
                      icon,
                      width: 88,
                      height: 88,
                      filterQuality: FilterQuality.medium,
                    ),
                  ),
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(text.appName),
                    ),
                  ),
                ],
              ),
              Expanded(
                // A long sentence gets a little smaller, never cut.
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: SizedBox(
                    width: size.width - 2 * KitSpace.xl,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            text.number(count),
                            style: KitType.number.copyWith(
                              fontSize: 104,
                              height: 1,
                              color: colors.primarySoft,
                            ),
                          ),
                        ),
                        Text(
                          text.shareLine(count),
                          style: KitType.title.copyWith(
                            color: colors.onPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Text(
                text.tagline,
                style: KitType.label.copyWith(color: colors.primarySoft),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
