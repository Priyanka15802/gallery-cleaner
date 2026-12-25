import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../l10n/app_text.dart';
import '../brand.g.dart';
import '../state/app_settings.dart';

/// The privacy policy, inside the app, because both stores ask for it here
/// too. The words are the website's, from `assets/privacy`.
class PrivacyScreen extends StatefulWidget {
  const PrivacyScreen({super.key});

  @override
  State<PrivacyScreen> createState() => _PrivacyScreenState();
}

class _PrivacyScreenState extends State<PrivacyScreen> {
  String? _language;
  late Future<String> _policy;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final language = AppText.of(context).localeName;
    if (language == _language) return;
    _language = language;
    // Few people open this often, so it need not stay in memory.
    // A language still waiting for its reader shows the English policy, until
    // a translation has been checked.
    final file = languages.containsKey(language) ? language : 'en';
    _policy = rootBundle.loadString('assets/privacy/$file.txt', cache: false);
  }

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        top: false,
        child: FutureBuilder<String>(
          future: _policy,
          builder: (context, policy) {
            if (!policy.hasData) return const SizedBox.shrink();
            final lines = privacyLines(
              policy.data!,
              iPhone: defaultTargetPlatform == TargetPlatform.iOS,
            );
            return SelectionArea(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  KitSpace.screen,
                  KitSpace.s,
                  KitSpace.screen,
                  KitSpace.l,
                ),
                children: KitPageWidth.each(<Widget>[
                  Semantics(
                    header: true,
                    child: Text(text.privacyTitle, style: KitType.title),
                  ),
                  for (final line in lines) _Line(line),
                  if (Brand.supportEmail.isNotEmpty) ...<Widget>[
                    // The owner's name is not known yet.
                    if (Brand.ownerName.isEmpty) ...<Widget>[
                      _Line('# ${text.settingsWrite}'),
                      _Line(text.privacyWrite),
                    ] else ...<Widget>[
                      _Line('# ${text.privacyWho}'),
                      _Line(text.privacyContact(Brand.ownerName)),
                    ],
                    // In large letters the address gets smaller where it does
                    // not fit, instead of breaking anywhere.
                    const FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: _Line(Brand.supportEmail),
                    ),
                  ],
                  _Line('# ${text.privacyOnline}'),
                  const _Line('${Brand.siteUrl}privacy.html'),
                ], insideMargins: true),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// The lines for this phone. A line may be for one kind of phone only, and
/// then starts with `android: ` or `iphone: `.
List<String> privacyLines(String policy, {required bool iPhone}) {
  final mine = iPhone ? 'iphone: ' : 'android: ';
  final others = iPhone ? 'android: ' : 'iphone: ';
  return <String>[
    for (final line in policy.trim().split('\n'))
      if (!line.startsWith(others))
        line.startsWith(mine) ? line.substring(mine.length) : line,
  ];
}

/// `# ` starts a heading and `- ` an item of a list.
class _Line extends StatelessWidget {
  const _Line(this.line);

  final String line;

  @override
  Widget build(BuildContext context) {
    final body = KitType.body.copyWith(color: KitColors.of(context).textMuted);
    if (line.startsWith('# ')) {
      return Padding(
        padding: const EdgeInsets.only(top: KitSpace.l),
        child: Semantics(
          header: true,
          child: Text(line.substring(2), style: KitType.label),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(top: KitSpace.s),
      child: line.startsWith('- ')
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: KitSpace.s,
              children: <Widget>[
                ExcludeSemantics(child: Text('•', style: body)),
                Expanded(child: Text(line.substring(2), style: body)),
              ],
            )
          : Text(line, style: body),
    );
  }
}
