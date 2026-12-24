import 'dart:async';

import 'package:contracts/contracts.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_text.dart';
import '../app_scope.dart';
import '../routes.dart';
import '../state/review_controller.dart';
import '../widgets/thumbnail.dart';
import '../words.dart';

class ReviewScreen extends StatefulWidget {
  const ReviewScreen({required this.shelf, super.key});

  final Shelf shelf;

  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> {
  late final ReviewController _review = ReviewController(
    AppScope.of(context).engine,
    widget.shelf,
  );
  bool _moving = false;

  @override
  void initState() {
    super.initState();
    unawaited(_review.load());
  }

  @override
  void dispose() {
    _review.dispose();
    super.dispose();
  }

  Future<void> _move() async {
    if (_moving) return;
    setState(() => _moving = true);
    try {
      await _moveTicked();
    } finally {
      if (mounted) setState(() => _moving = false);
    }
  }

  Future<void> _moveTicked() async {
    final scope = AppScope.of(context);
    final navigator = Navigator.of(context);
    if (proShelves.contains(widget.shelf) &&
        await scope.store.status().first != ProStatus.pro) {
      if (mounted) unawaited(navigator.pushNamed(Routes.pro));
      return;
    }
    if (!mounted) return;
    final ids = _review.tickedIds;
    final yes = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) =>
          _ConfirmSheet(count: ids.length, bytes: _review.tickedBytes),
    );
    if (yes != true || !mounted) return;
    final result = await scope.engine.moveToBin(ids);
    scope.binLog.moved(result.changedIds);
    if (!mounted) return;
    if (result.changedIds.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppText.of(context).moveCancelled)),
      );
      return;
    }
    unawaited(navigator.pushReplacementNamed(Routes.done, arguments: result));
  }

  Future<void> _enlarge(Finding finding) =>
      showDialog<void>(context: context, builder: (_) => _LargeView(finding));

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final note = text.shelfNote(widget.shelf);
    return Scaffold(
      appBar: AppBar(title: Text(text.shelf(widget.shelf))),
      body: ListenableBuilder(
        listenable: _review,
        builder: (context, _) {
          final items = _review.items;
          return CustomScrollView(
            slivers: <Widget>[
              if (note != null)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    child: Text(note),
                  ),
                ),
              if (items.isEmpty && !_review.isLoading)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(text.reviewEmpty),
                  ),
                ),
              SliverGrid.builder(
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 140,
                  mainAxisSpacing: 2,
                  crossAxisSpacing: 2,
                ),
                itemCount: items.length,
                itemBuilder: (context, i) {
                  final id = items[i].item.id;
                  return _ReviewTile(
                    items[i],
                    key: ValueKey<String>(id),
                    ticked: _review.canPick ? _review.isTicked(id) : null,
                    onTap: _review.canPick
                        ? () => _review.toggle(id)
                        : () => _enlarge(items[i]),
                    onHold: () => _enlarge(items[i]),
                  );
                },
              ),
            ],
          );
        },
      ),
      bottomNavigationBar: !_review.canPick
          ? null
          : ListenableBuilder(
              listenable: _review,
              builder: (context, _) => SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    spacing: 16,
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          '${text.reviewPicked(_review.tickedCount, text.number(_review.tickedCount))}\n'
                          '${text.size(_review.tickedBytes)}',
                        ),
                      ),
                      Flexible(
                        child: FilledButton(
                          onPressed:
                              _review.isLoading ||
                                  _review.tickedCount == 0 ||
                                  _moving
                              ? null
                              : _move,
                          child: Text(text.reviewMove),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}

String _date(BuildContext context, Finding finding) => AppText.of(context)
    .imageFrom(
      MaterialLocalizations.of(context).formatMediumDate(finding.item.addedAt),
    );

class _ReviewTile extends StatelessWidget {
  const _ReviewTile(
    this.finding, {
    required this.ticked,
    required this.onTap,
    required this.onHold,
    super.key,
  });

  final Finding finding;

  /// Null when this shelf offers no ticks.
  final bool? ticked;
  final VoidCallback onTap;
  final VoidCallback onHold;

  @override
  Widget build(BuildContext context) {
    final colours = Theme.of(context).colorScheme;
    return Semantics(
      label: _date(context, finding),
      checked: ticked,
      button: ticked == null,
      child: GestureDetector(
        onTap: onTap,
        onLongPress: onHold,
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            Thumbnail(finding.item.id),
            if (ticked != null)
              Align(
                alignment: AlignmentDirectional.topEnd,
                child: Container(
                  margin: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: ticked! ? colours.primary : colours.surface,
                    border: Border.all(color: colours.outline),
                  ),
                  child: Icon(
                    Icons.check,
                    size: 20,
                    color: ticked! ? colours.onPrimary : Colors.transparent,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _LargeView extends StatelessWidget {
  const _LargeView(this.finding);

  final Finding finding;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final lines = <String>[
      ...finding.guards.map(text.guard),
      ...finding.reasons.map(text.reason),
    ];
    return Dialog(
      clipBehavior: Clip.antiAlias,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            AspectRatio(
              aspectRatio: finding.item.width / finding.item.height,
              child: Semantics(
                image: true,
                label: _date(context, finding),
                child: Thumbnail(
                  finding.item.id,
                  size: 1024,
                  fit: BoxFit.contain,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 8,
                children: <Widget>[
                  Text(
                    text.whyHere,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  for (final line in lines) Text(line),
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(
                        MaterialLocalizations.of(context).closeButtonLabel,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ConfirmSheet extends StatelessWidget {
  const _ConfirmSheet({required this.count, required this.bytes});

  final int count;
  final int bytes;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: <Widget>[
            Text(
              text.confirmTitle(count, text.number(count)),
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            Text(text.confirmBody(count)),
            Text(text.confirmSize(text.size(bytes))),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(text.reviewMove),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(text.cancel),
            ),
          ],
        ),
      ),
    );
  }
}
