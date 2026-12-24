import 'package:contracts/contracts.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_text.dart';
import '../app_scope.dart';
import '../words.dart';
import 'page_body.dart';

/// What is in the bin and what can be done about it. Done and Bin share it,
/// so the rule "nothing is freed before the bin is emptied" lives here once.
class BinPanel extends StatefulWidget {
  const BinPanel({
    this.heading,
    this.failedCount = 0,
    this.offerRestore = false,
    this.lastAction,
    super.key,
  });

  final String? heading;
  final int failedCount;
  final bool offerRestore;
  final Widget? lastAction;

  @override
  State<BinPanel> createState() => _BinPanelState();
}

class _BinPanelState extends State<BinPanel> {
  BinState? _bin;
  bool _busy = false;

  /// What the phone confirmed as deleted for good. Null until then.
  int? _freedBytes;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final bin = await AppScope.of(context).engine.binState();
    if (mounted) setState(() => _bin = bin);
  }

  Future<void> _run(
    Future<BinResult> Function() action, {
    required bool emptying,
  }) async {
    final log = AppScope.of(context).binLog;
    setState(() => _busy = true);
    try {
      final result = await action();
      log.left(result.changedIds);
      if (!mounted) return;
      final count = result.changedIds.length;
      if (emptying && count > 0) {
        _freedBytes = result.bytes;
      } else if (count > 0) {
        final text = AppText.of(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(text.binRestored(count, text.number(count)))),
        );
      }
      await _load();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final style = Theme.of(context).textTheme;
    final scope = AppScope.of(context);
    final bin = _bin;
    final freed = _freedBytes;
    final full = bin != null && bin.count > 0;
    final heading = widget.heading;
    final restorable = scope.binLog.ids;
    return PageBody(
      actions: <Widget>[
        if (full && bin.canEmptyInApp)
          FilledButton(
            onPressed: _busy
                ? null
                : () => _run(scope.engine.emptyBin, emptying: true),
            child: Text(text.binEmptyNow),
          ),
        if (widget.offerRestore &&
            full &&
            bin.canRestoreInApp &&
            restorable.isNotEmpty)
          OutlinedButton(
            onPressed: _busy
                ? null
                : () => _run(
                    () => scope.engine.restoreFromBin(restorable),
                    emptying: false,
                  ),
            child: Text(text.binRestoreAll),
          ),
        ?widget.lastAction,
      ],
      children: <Widget>[
        if (heading != null) Text(heading, style: style.headlineMedium),
        if (full) ...<Widget>[
          Text(
            text.binHolds(
              bin.count,
              text.number(bin.count),
              text.size(bin.bytes),
            ),
            style: style.bodyLarge,
          ),
          if (!bin.canEmptyInApp) Text(text.binStepsEmpty),
          if (!bin.canRestoreInApp) Text(text.binStepsRestore),
        ] else if (bin != null)
          Text(
            freed == null ? text.binNothing : text.binFreed(text.size(freed)),
            style: style.bodyLarge,
          ),
        if (widget.failedCount > 0)
          Text(
            text.someFailed(
              widget.failedCount,
              text.number(widget.failedCount),
            ),
          ),
      ],
    );
  }
}
