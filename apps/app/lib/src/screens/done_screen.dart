import 'package:contracts/contracts.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_text.dart';
import '../widgets/bin_panel.dart';

class DoneScreen extends StatelessWidget {
  const DoneScreen({required this.result, super.key});

  final BinResult result;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    return Scaffold(
      appBar: AppBar(),
      body: BinPanel(
        heading: text.doneTitle,
        failedCount: result.failedIds.length,
        lastAction: TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(text.backToShelves),
        ),
      ),
    );
  }
}
