import 'dart:async';

import 'package:contracts/contracts.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_text.dart';
import '../app_scope.dart';
import '../routes.dart';
import '../state/scan_controller.dart';
import '../widgets/thumbnail.dart';
import '../words.dart';

/// Scan and reveal in one place: the shelves grow while the scan runs, and
/// the person can open one before it ends.
class ShelvesScreen extends StatefulWidget {
  const ShelvesScreen({super.key});

  @override
  State<ShelvesScreen> createState() => _ShelvesScreenState();
}

class _ShelvesScreenState extends State<ShelvesScreen> {
  late final ScanController _scan = AppScope.of(context).scan;

  @override
  void initState() {
    super.initState();
    // Not during the first build, because starting tells listeners at once.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _scan.start();
    });
  }

  Future<void> _open(String route, [Object? arguments]) async {
    await Navigator.of(context).pushNamed(route, arguments: arguments);
    // Items may have been moved or brought back in the meantime.
    if (mounted) unawaited(_scan.refresh());
  }

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(text.shelvesTitle),
        actions: <Widget>[
          IconButton(
            onPressed: () => _open(Routes.bin),
            tooltip: text.binTitle,
            icon: const Icon(Icons.delete_outline),
          ),
          IconButton(
            onPressed: () => _open(Routes.settings),
            tooltip: text.settingsTitle,
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: _scan,
        builder: (context, _) {
          final shelves = _scan.shelves;
          return ListView(
            children: <Widget>[
              _Header(_scan),
              for (final shelf in shelves)
                _ShelfTile(
                  shelf,
                  key: ValueKey<Shelf>(shelf.shelf),
                  onTap: () => _open(Routes.review, shelf.shelf),
                ),
              if (shelves.isEmpty && _scan.progress?.stage == ScanStage.done)
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(text.nothingFound),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(this.scan);

  final ScanController scan;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final style = Theme.of(context).textTheme;
    final progress = scan.progress;
    final total = progress?.total ?? 0;
    final done = progress?.done ?? 0;
    final stage = progress?.stage;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: <Widget>[
          Text(
            text.scanFound(
              scan.pickedCount,
              text.number(scan.pickedCount),
              text.size(scan.pickedBytes),
            ),
            style: style.headlineMedium,
          ),
          Text(text.scanFoundNote, style: style.bodyLarge),
          if (scan.isRunning) ...<Widget>[
            LinearProgressIndicator(value: total == 0 ? null : done / total),
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    '${text.scanLooking}\n'
                    '${text.scanProgress(text.number(done), text.number(total))}',
                  ),
                ),
                TextButton(onPressed: scan.stop, child: Text(text.scanStop)),
              ],
            ),
          ] else if (stage == ScanStage.cancelled ||
              stage == ScanStage.failed) ...<Widget>[
            Text(
              stage == ScanStage.failed ? text.scanFailed : text.scanStopped,
            ),
            FilledButton.tonal(
              onPressed: scan.start,
              child: Text(
                stage == ScanStage.failed ? text.tryAgain : text.scanContinue,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ShelfTile extends StatelessWidget {
  const _ShelfTile(this.summary, {required this.onTap, super.key});

  final ShelfSummary summary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    return ListTile(
      onTap: onTap,
      leading: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: SizedBox.square(
          dimension: 56,
          child: summary.coverIds.isEmpty
              ? null
              : Thumbnail(summary.coverIds.first),
        ),
      ),
      title: Text(text.shelf(summary.shelf)),
      subtitle: Text(
        text.scanFound(
          summary.count,
          text.number(summary.count),
          text.size(summary.bytes),
        ),
      ),
      trailing: proShelves.contains(summary.shelf) ? Text(text.proBadge) : null,
    );
  }
}
