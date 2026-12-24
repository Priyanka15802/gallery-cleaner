import 'package:material_ui/material_ui.dart';

import '../../l10n/app_text.dart';
import '../widgets/bin_panel.dart';

class BinScreen extends StatelessWidget {
  const BinScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(AppText.of(context).binTitle)),
    body: const BinPanel(offerRestore: true),
  );
}
