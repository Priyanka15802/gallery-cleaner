import 'dart:typed_data';

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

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
    return engine.thumbnail(id, size: size);
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Uint8List?>(
    future: _bytes,
    builder: (context, snapshot) {
      final bytes = snapshot.data;
      if (bytes != null) {
        return Image.memory(
          bytes,
          fit: widget.fit,
          gaplessPlayback: true,
          excludeFromSemantics: true,
        );
      }
      final waiting = snapshot.connectionState != ConnectionState.done;
      return ColoredBox(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        child: waiting
            ? null
            : Center(
                child: Icon(
                  Icons.image_not_supported_outlined,
                  semanticLabel: AppText.of(context).imageGone,
                ),
              ),
      );
    },
  );
}
