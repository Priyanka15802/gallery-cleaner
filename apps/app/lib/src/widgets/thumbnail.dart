import 'dart:typed_data';

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../l10n/app_text.dart';
import '../app_scope.dart';

/// One image from the phone, filling the space it gets.
class Thumbnail extends StatefulWidget {
  const Thumbnail(
    this.id, {
    this.size = 256,
    this.fit = BoxFit.cover,
    super.key,
  });

  final String id;
  final int size;
  final BoxFit fit;

  /// The last pictures shown, so that an image flying into the lens (C42)
  /// looks as it did on its shelf from the first frame. Only the flight reads
  /// them; every thumbnail still asks the engine.
  static final Map<String, Uint8List> _recent = <String, Uint8List>{};
  static const int _remembered = 48;

  /// The same bytes as last shown for [id] at [size], or null.
  static Uint8List? remembered(String id, {int size = 256}) =>
      _recent['$id@$size'];

  static void _remember(String id, int size, Uint8List bytes) {
    final key = '$id@$size';
    _recent
      ..remove(key)
      ..[key] = bytes;
    if (_recent.length > _remembered) _recent.remove(_recent.keys.first);
  }

  @override
  State<Thumbnail> createState() => _ThumbnailState();
}

class _ThumbnailState extends State<Thumbnail> {
  late Future<Uint8List?> _bytes;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(Thumbnail old) {
    super.didUpdateWidget(old);
    if (old.id != widget.id || old.size != widget.size) _load();
  }

  void _load() => _bytes = _fetch(widget.id, widget.size);

  /// Waits while the person scrolls very fast, so that the phone does not read
  /// hundreds of images nobody sees.
  Future<Uint8List?> _fetch(String id, int size) async {
    final engine = AppScope.of(context).engine;
    // The scroll position cannot be asked before the first build is over.
    await Future<void>.value();
    while (mounted && Scrollable.recommendDeferredLoadingForContext(context)) {
      await SchedulerBinding.instance.endOfFrame;
    }
    if (!mounted || widget.id != id) return null;
    final bytes = await engine.thumbnail(id, size: size);
    if (bytes != null) Thumbnail._remember(id, size, bytes);
    return bytes;
  }

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: KitColors.of(context).surfaceMuted,
    child: FutureBuilder<Uint8List?>(
      future: _bytes,
      builder: (context, snapshot) {
        final bytes = snapshot.data;
        if (bytes != null) {
          return Image.memory(
            bytes,
            fit: widget.fit,
            gaplessPlayback: true,
            excludeFromSemantics: true,
            frameBuilder: (context, picture, frame, atOnce) => atOnce
                ? picture
                : AnimatedOpacity(
                    opacity: frame == null ? 0 : 1,
                    duration: KitMotion.of(context, KitMotion.quick),
                    child: picture,
                  ),
          );
        }
        final waiting = snapshot.connectionState != ConnectionState.done;
        return waiting
            ? const SizedBox.expand()
            : Center(
                child: Icon(
                  Icons.image_not_supported_outlined,
                  color: KitColors.of(context).textMuted,
                  semanticLabel: AppText.of(context).imageGone,
                ),
              );
      },
    ),
  );
}
