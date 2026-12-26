import 'package:contracts/contracts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../l10n/app_text.dart';
import '../app_scope.dart';
import '../widgets/page_body.dart';
import '../words.dart';

class ProScreen extends StatefulWidget {
  const ProScreen({super.key});

  @override
  State<ProScreen> createState() => _ProScreenState();
}

enum _Busy { buying, restoring }

class _ProScreenState extends State<ProScreen> {
  late final StoreApi _store = AppScope.of(context).store;
  late final Stream<ProStatus> _status = _store.status();
  late Future<ProOffer?> _offer = _store.offer();
  _Busy? _busy;

  /// Stays on the screen, because a payment is too important for a message
  /// that disappears.
  String? _note;

  Future<void> _run(_Busy what) async {
    setState(() {
      _busy = what;
      _note = null;
    });
    final outcome = await switch (what) {
      _Busy.buying => _store.buy(),
      _Busy.restoring => _store.restore(),
    };
    if (!mounted) return;
    final text = AppText.of(context);
    final restoring = what == _Busy.restoring;
    if (outcome == PurchaseOutcome.bought) KitTouch.done();
    if (outcome == PurchaseOutcome.failed) KitTouch.failed();
    setState(() {
      _busy = null;
      _note = switch (outcome) {
        // The screen itself changes.
        PurchaseOutcome.bought || PurchaseOutcome.alreadyOwned => null,
        PurchaseOutcome.cancelled => null,
        PurchaseOutcome.pending => text.proPending,
        PurchaseOutcome.unavailable =>
          restoring ? text.proNotFound : text.proUnavailable,
        PurchaseOutcome.failed =>
          restoring ? text.proUnavailable : text.proFailed,
      };
    });
  }

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(text.proTitle)),
      body: StreamBuilder<ProStatus>(
        stream: _status,
        builder: (context, status) => status.data == ProStatus.pro
            ? PageBody(children: <Widget>[_Note(text.proOwned)])
            : FutureBuilder<ProOffer?>(future: _offer, builder: _buildOffer),
      ),
    );
  }

  Widget _buildOffer(BuildContext context, AsyncSnapshot<ProOffer?> offer) {
    final text = AppText.of(context);
    final colours = KitColors.of(context);
    final waiting = offer.connectionState != ConnectionState.done;
    final price = waiting ? null : offer.data?.priceText;
    final note =
        _note ?? (waiting || price != null ? null : text.proUnavailable);
    return PageBody(
      actions: <Widget>[
        if (note != null) KitArrive(child: _Note(note)),
        if (price != null)
          KitButton(
            label: text.proBuy(price),
            busy: _busy == _Busy.buying,
            onPressed: _busy == null ? () => _run(_Busy.buying) : null,
          )
        else
          KitButton(
            label: waiting ? text.proAsking : text.proTryAgain,
            busy: waiting,
            onPressed: () => setState(() {
              _note = null;
              _offer = _store.offer();
            }),
          ),
        KitButton(
          label: text.proRestore,
          kind: KitButtonKind.quiet,
          busy: _busy == _Busy.restoring,
          onPressed: _busy == null ? () => _run(_Busy.restoring) : null,
        ),
      ],
      children: <Widget>[
        KitHeading(
          child: Text(
            text.proWhat,
            style: KitType.heading.copyWith(color: colours.text),
          ),
        ),
        for (final shelf in proShelves)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: KitSpace.m,
            children: <Widget>[
              LineIcon(
                Icons.check,
                beside: KitType.body,
                color: colours.accent,
              ),
              Expanded(
                child: Text(
                  text.shelf(shelf),
                  style: KitType.body.copyWith(color: colours.text),
                ),
              ),
            ],
          ),
        if (AppScope.of(context).engine is VideoApi)
          Text(
            text.proVideos,
            style: KitType.body.copyWith(color: colours.text),
          ),
        if (AppScope.of(context).engine is ScreenshotApi)
          Text(
            text.proScreenshots,
            style: KitType.body.copyWith(color: colours.text),
          ),
        if (AppScope.of(context).reminders.exist)
          Text(
            text.proReminders,
            style: KitType.body.copyWith(color: colours.text),
          ),
        Text(
          text.proOnce,
          style: KitType.body.copyWith(color: colours.textMuted),
        ),
      ],
    );
  }
}

class _Note extends StatelessWidget {
  const _Note(this.words);

  final String words;

  @override
  Widget build(BuildContext context) {
    final colours = KitColors.of(context);
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(KitSpace.m),
        decoration: BoxDecoration(
          color: colours.primarySoft,
          borderRadius: KitShape.card,
        ),
        child: Text(
          words,
          style: KitType.body.copyWith(color: colours.onPrimarySoft),
        ),
      ),
    );
  }
}
