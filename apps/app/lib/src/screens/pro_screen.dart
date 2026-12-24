import 'package:contracts/contracts.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_text.dart';
import '../app_scope.dart';
import '../widgets/page_body.dart';
import '../words.dart';

class ProScreen extends StatefulWidget {
  const ProScreen({super.key});

  @override
  State<ProScreen> createState() => _ProScreenState();
}

class _ProScreenState extends State<ProScreen> {
  late final StoreApi _store = AppScope.of(context).store;
  late final Stream<ProStatus> _status = _store.status();
  late final Future<ProOffer?> _offer = _store.offer();

  Future<void> _run(
    Future<PurchaseOutcome> Function() action, {
    bool restoring = false,
  }) async {
    final outcome = await action();
    if (!mounted) return;
    final text = AppText.of(context);
    final message = switch (outcome) {
      // The screen itself shows these two.
      PurchaseOutcome.bought || PurchaseOutcome.alreadyOwned => null,
      PurchaseOutcome.cancelled => null,
      PurchaseOutcome.pending => text.proPending,
      PurchaseOutcome.unavailable =>
        restoring ? text.proNotFound : text.proUnavailable,
      PurchaseOutcome.failed => text.proFailed,
    };
    if (message != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final style = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(text.proTitle)),
      body: StreamBuilder<ProStatus>(
        stream: _status,
        builder: (context, status) {
          if (status.data == ProStatus.pro) {
            return PageBody(
              children: <Widget>[Text(text.proOwned, style: style.bodyLarge)],
            );
          }
          return FutureBuilder<ProOffer?>(
            future: _offer,
            builder: (context, offer) {
              final price = offer.data?.priceText;
              return PageBody(
                actions: <Widget>[
                  if (price != null)
                    FilledButton(
                      onPressed: () => _run(_store.buy),
                      child: Text(text.proBuy(price)),
                    )
                  else if (offer.connectionState == ConnectionState.done)
                    Text(text.proUnavailable),
                  TextButton(
                    onPressed: () => _run(_store.restore, restoring: true),
                    child: Text(text.proRestore),
                  ),
                ],
                children: <Widget>[
                  Text(text.proWhat, style: style.titleLarge),
                  for (final shelf in proShelves)
                    Text(text.shelf(shelf), style: style.bodyLarge),
                  Text(text.proOnce, style: style.bodyLarge),
                ],
              );
            },
          );
        },
      ),
    );
  }
}
