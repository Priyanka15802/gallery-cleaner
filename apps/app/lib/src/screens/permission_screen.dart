import 'dart:async';

import 'package:contracts/contracts.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../l10n/app_text.dart';
import '../app_scope.dart';
import '../routes.dart';
import '../widgets/page_body.dart';

/// Says why, then asks. Every answer leads somewhere: full access goes on by
/// itself, the other four each get their own words and buttons here.
class PermissionScreen extends StatefulWidget {
  const PermissionScreen({super.key});

  @override
  State<PermissionScreen> createState() => _PermissionScreenState();
}

class _PermissionScreenState extends State<PermissionScreen> {
  late final EngineApi _engine = AppScope.of(context).engine;
  late final AppLifecycleListener _lifecycle;
  PhotoAccess _access = PhotoAccess.notAsked;
  bool _asking = false;

  @override
  void initState() {
    super.initState();
    // The person may come back from the phone's settings with a new answer.
    _lifecycle = AppLifecycleListener(
      onResume: () {
        if (!_asking) unawaited(_check());
      },
    );
    unawaited(_check());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _check() async {
    final access = await _engine.access();
    // The answer to a question asked in the meantime counts more.
    if (!_asking) _take(access);
  }

  Future<void> _ask() async {
    setState(() => _asking = true);
    try {
      _take(await _engine.requestAccess());
    } finally {
      if (mounted) setState(() => _asking = false);
    }
  }

  void _take(PhotoAccess access) {
    if (!mounted || !(ModalRoute.of(context)?.isCurrent ?? true)) return;
    setState(() => _access = access);
    if (access == PhotoAccess.full) _goOn();
  }

  void _goOn() =>
      unawaited(Navigator.of(context).pushReplacementNamed(Routes.shelves));

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final muted = KitType.body.copyWith(color: KitColors.of(context).textMuted);
    final selected = _access == PhotoAccess.selectedOnly;
    final answer = switch (_access) {
      PhotoAccess.selectedOnly => text.permissionSelected,
      PhotoAccess.denied => text.permissionDenied,
      PhotoAccess.blocked => text.permissionBlocked,
      PhotoAccess.notAsked || PhotoAccess.full => null,
    };
    return Scaffold(
      appBar: AppBar(),
      body: PageBody(
        actions: switch (_access) {
          PhotoAccess.notAsked || PhotoAccess.full => <Widget>[
            KitButton(
              label: text.permissionButton,
              onPressed: _ask,
              busy: _asking,
            ),
          ],
          PhotoAccess.denied => <Widget>[
            KitButton(
              label: text.permissionAskAgain,
              onPressed: _ask,
              busy: _asking,
            ),
          ],
          PhotoAccess.selectedOnly => <Widget>[
            KitButton(label: text.permissionUseSelected, onPressed: _goOn),
            KitButton(
              label: text.permissionAllowAll,
              kind: KitButtonKind.secondary,
              onPressed: _engine.openSystemSettings,
            ),
          ],
          PhotoAccess.blocked => <Widget>[
            KitButton(
              label: text.permissionOpenSettings,
              onPressed: _engine.openSystemSettings,
            ),
          ],
        },
        children: <Widget>[
          Semantics(
            header: true,
            child: Text(
              selected ? text.permissionSelectedTitle : text.permissionTitle,
              style: KitType.title,
            ),
          ),
          if (answer != null) KitArrive(child: _Answer(answer)),
          if (!selected) ...<Widget>[
            Text(text.permissionWhy, style: KitType.body),
            if (answer == null) Text(text.permissionNext, style: KitType.label),
            if (defaultTargetPlatform == TargetPlatform.android)
              Text(text.permissionNoInternet, style: muted),
          ],
        ],
      ),
    );
  }
}

/// What the person's answer means, read aloud when it appears.
class _Answer extends StatelessWidget {
  const _Answer(this.words);

  final String words;

  @override
  Widget build(BuildContext context) {
    final colors = KitColors.of(context);
    return Semantics(
      liveRegion: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.primarySoft,
          borderRadius: KitShape.card,
        ),
        child: Padding(
          padding: const EdgeInsets.all(KitSpace.m),
          child: Text(
            words,
            style: KitType.body.copyWith(color: colors.onPrimarySoft),
          ),
        ),
      ),
    );
  }
}
