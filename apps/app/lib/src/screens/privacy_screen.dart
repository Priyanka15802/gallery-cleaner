import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../l10n/app_text.dart';
import '../app_scope.dart';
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
        bottom: false,
        child: FutureBuilder<String>(
          future: _policy,
          builder: (context, policy) {
            if (!policy.hasData) return const SizedBox.shrink();
            final lines = privacyLines(
              policy.data!,
              iPhone: defaultTargetPlatform == TargetPlatform.iOS,
              notice: AppScope.of(context).notice.exist,
              ownPhoto: AppScope.of(context).keptPhoto.exist,
              behind: AppScope.of(context).scan.goesOnBehind,
            );
            return SelectionArea(
              child: ListView(
                padding: EdgeInsets.fromLTRB(
                  KitSpace.screen,
                  KitSpace.s,
                  KitSpace.screen,
                  KitSpace.pageEnd(context),
                ),
                children: KitPageWidth.each(<Widget>[
                  KitHeading(
                    ofScreen: true,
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

/// The lines for this phone and this build. A line may be for one kind of
/// phone only, and then starts with `android: ` or `iphone: `. One about a
/// part that not every engine has starts with `notice: ` ("Tell me when it's
/// done"), `photo: ` ("You kept this one") or `behind: ` (a search that goes on
/// while the person uses other apps).
List<String> privacyLines(
  String policy, {
  required bool iPhone,
  bool notice = true,
  bool ownPhoto = true,
  bool behind = true,
}) {
  final shown = <String, bool>{
    'android: ': !iPhone,
    'iphone: ': iPhone,
    'notice: ': notice,
    'photo: ': ownPhoto,
    'behind: ': behind,
  };
  return <String>[
    for (final line in policy.trim().split('\n'))
      if (shown.keys.where(line.startsWith).firstOrNull
          case final String mark) ...<String>[
        if (shown[mark]!) line.substring(mark.length),
      ] else
        line,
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
        child: KitHeading(child: Text(line.substring(2), style: KitType.label)),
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
