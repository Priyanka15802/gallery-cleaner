import 'package:material_ui/material_ui.dart';

import '../../l10n/app_text.dart';
import '../app_scope.dart';
import '../brand.g.dart';
import '../routes.dart';

/// Language, Pro and licences. The rest comes in task B7.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final settings = AppScope.of(context).settings;
    return Scaffold(
      appBar: AppBar(title: Text(text.settingsTitle)),
      body: ListView(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Text(
              text.settingsLanguage,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          ListenableBuilder(
            listenable: settings,
            builder: (context, _) => RadioGroup<String>(
              groupValue: settings.locale?.languageCode ?? '',
              onChanged: (code) => settings.locale =
                  code == null || code.isEmpty ? null : Locale(code),
              child: Column(
                children: <Widget>[
                  RadioListTile<String>(
                    value: '',
                    title: Text(text.settingsPhoneLanguage),
                  ),
                  // Each language is always written in its own script.
                  const RadioListTile<String>(
                    value: 'en',
                    title: Text('English'),
                  ),
                  const RadioListTile<String>(
                    value: 'hi',
                    title: Text('हिन्दी'),
                  ),
                ],
              ),
            ),
          ),
          const Divider(),
          ListTile(
            title: Text(text.proTitle),
            onTap: () => Navigator.of(context).pushNamed(Routes.pro),
          ),
          ListTile(
            title: Text(text.settingsLicences),
            onTap: () =>
                showLicensePage(context: context, applicationName: Brand.name),
          ),
        ],
      ),
    );
  }
}
