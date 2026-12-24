import 'dart:async';

import 'package:contracts/contracts.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_text.dart';
import '../app_scope.dart';
import '../routes.dart';
import '../widgets/page_body.dart';

class PermissionScreen extends StatefulWidget {
  const PermissionScreen({super.key});

  @override
  State<PermissionScreen> createState() => _PermissionScreenState();
}

class _PermissionScreenState extends State<PermissionScreen> {
  PhotoAccess _access = PhotoAccess.notAsked;

  Future<void> _ask() async {
    final access = await AppScope.of(context).engine.requestAccess();
    if (!mounted) return;
    if (access == PhotoAccess.full || access == PhotoAccess.selectedOnly) {
      unawaited(Navigator.of(context).pushReplacementNamed(Routes.shelves));
    } else {
      setState(() => _access = access);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final style = Theme.of(context).textTheme;
    final blocked = _access == PhotoAccess.blocked;
    return Scaffold(
      appBar: AppBar(),
      body: PageBody(
        actions: <Widget>[
          if (blocked)
            FilledButton(
              onPressed: AppScope.of(context).engine.openSystemSettings,
              child: Text(text.permissionOpenSettings),
            ),
          if (blocked)
            TextButton(onPressed: _ask, child: Text(text.tryAgain))
          else
            FilledButton(onPressed: _ask, child: Text(text.permissionButton)),
        ],
        children: <Widget>[
          Text(text.permissionTitle, style: style.headlineMedium),
          Text(text.permissionWhy, style: style.bodyLarge),
          if (defaultTargetPlatform == TargetPlatform.android)
            Text(text.permissionNoInternet, style: style.bodyLarge),
          if (_access == PhotoAccess.denied)
            Text(text.permissionDenied, style: style.bodyLarge),
          if (blocked) Text(text.permissionBlocked, style: style.bodyLarge),
        ],
      ),
    );
  }
}
