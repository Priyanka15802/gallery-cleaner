import 'dart:async';

import 'package:contracts/contracts.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_text.dart';
import '../app_scope.dart';
import '../brand.g.dart';
import '../routes.dart';
import '../widgets/page_body.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  Future<void> _start(BuildContext context) async {
    final access = await AppScope.of(context).engine.access();
    if (!context.mounted) return;
    final canRead =
        access == PhotoAccess.full || access == PhotoAccess.selectedOnly;
    unawaited(
      Navigator.of(context)
          .pushReplacementNamed(canRead ? Routes.shelves : Routes.permission),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final style = Theme.of(context).textTheme;
    final hindi = Localizations.localeOf(context).languageCode == 'hi';
    return Scaffold(
      appBar: AppBar(
        actions: <Widget>[
          TextButton(
            onPressed: () => AppScope.of(context).settings.locale = Locale(
              hindi ? 'en' : 'hi',
            ),
            child: Text(text.otherLanguage),
          ),
        ],
      ),
      body: PageBody(
        actions: <Widget>[
          FilledButton(
            onPressed: () => _start(context),
            child: Text(text.welcomeButton),
          ),
        ],
        children: <Widget>[
          Text(hindi ? Brand.nameHindi : Brand.name, style: style.titleLarge),
          Text(text.welcomeLine, style: style.headlineMedium),
        ],
      ),
    );
  }
}
