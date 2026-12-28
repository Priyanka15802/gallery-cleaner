import 'dart:async';

import 'package:contracts/contracts.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../l10n/app_text.dart';
import '../app_scope.dart';
import '../brand.g.dart';
import '../routes.dart';
import '../state/app_settings.dart';
import '../state/mail_app.dart';
import '../words.dart';

/// Language, text size, Pro, erasing, and what the app is.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

enum _Erase { now, binFirst }

class _SettingsScreenState extends State<SettingsScreen> {
  late final AppScope _app = AppScope.of(context);
  late final StreamSubscription<ProStatus> _watching;
  ProStatus _pro = ProStatus.unknown;
  bool _restoring = false;
  bool _erasing = false;

  /// From the tap on "Erase this app's data" until its question is answered. The
  /// phone may take a moment to say what is in the bin, and a second tap in that
  /// time must not ask twice.
  bool _asking = false;

  /// The answer to "Restore purchase". It stays, because a payment is too
  /// important for a message that disappears.
  PurchaseOutcome? _restored;

  @override
  void initState() {
    super.initState();
    unawaited(_app.keptPhoto.load());
    _watching = _app.store.status().listen(
      (status) => setState(() => _pro = status),
    );
  }

  @override
  void dispose() {
    unawaited(_watching.cancel());
    super.dispose();
  }

  Future<void> _restore() async {
    setState(() {
      _restoring = true;
      _restored = null;
    });
    final outcome = await _app.store.restore();
    if (!mounted) return;
    setState(() {
      _restoring = false;
      _restored = outcome;
    });
  }

  Future<void> _askToErase() async {
    if (_asking) return;
    _asking = true;
    final _Erase? answer;
    try {
      answer = await _eraseAnswer();
    } finally {
      _asking = false;
    }
    if (!mounted) return;
    switch (answer) {
      case _Erase.now:
        await _erase();
      case _Erase.binFirst:
        unawaited(Navigator.of(context).pushNamed(Routes.bin));
      case null:
    }
  }

  Future<_Erase?> _eraseAnswer() async {
    BinState? bin;
    try {
      bin = await _app.engine.binState();
    } on Exception {
      // The question is still right without the line about the bin.
    }
    if (!mounted) return null;
    final text = AppText.of(context);
    // On iPhone the Photos app brings images back, so nothing changes there.
    final waiting = bin != null && bin.canRestoreInApp ? bin.count : 0;
    return showKitSheet<_Erase>(
      context,
      title: text.eraseAsk,
      message: <String>[
        text.eraseWhat,
        if (waiting > 0) text.eraseBin(waiting, text.number(waiting)),
        if (_pro == ProStatus.pro) text.erasePro,
      ].join('\n\n'),
      actions: (context) => <Widget>[
        if (waiting > 0)
          KitButton(
            label: text.eraseOpenBin,
            onPressed: () => Navigator.of(context).pop(_Erase.binFirst),
          ),
        KitButton(
          label: text.eraseNow,
          kind: waiting > 0 ? KitButtonKind.secondary : KitButtonKind.primary,
          onPressed: () => Navigator.of(context).pop(_Erase.now),
        ),
        KitButton(
          label: text.cancel,
          kind: KitButtonKind.quiet,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }

  Future<void> _erase() async {
    setState(() => _erasing = true);
    var erased = false;
    try {
      await _app.scan.erase();
      await _app.reminders.forget();
      await _app.notice.forget();
      await _app.keptPhoto.forget();
      await _app.binLog.clear();
      await _app.notes.forgetAll();
      _app.settings.reset();
      erased = true;
    } on Exception {
      // Said below. Trying again starts from the beginning.
    }
    if (!mounted) return;
    setState(() => _erasing = false);
    erased ? KitTouch.done() : KitTouch.failed();
    if (!erased) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(AppText.of(context).eraseFailed)));
      return;
    }
    unawaited(
      Navigator.of(
        context,
      ).pushNamedAndRemoveUntil(Routes.welcome, (_) => false, arguments: true),
    );
  }

  Future<void> _remind(bool on) async {
    if (await _app.reminders.choose(on: on) || !mounted) return;
    KitTouch.failed();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppText.of(context).remindersFailed)),
    );
  }

  Future<void> _write() async {
    if (await MailApp.write()) return;
    await Clipboard.setData(const ClipboardData(text: Brand.supportEmail));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppText.of(context).settingsWriteCopied)),
    );
  }

  /// A switch for people who have Pro, and the way to Pro for others. Whoever
  /// has reminders can always turn them off, also while the store is silent.
  List<Widget> _reminders(AppText text) {
    final reminders = _app.reminders;
    if (!reminders.exist) return const <Widget>[];
    if (!reminders.hasPro && reminders.state == ReminderStatus.off) {
      return <Widget>[
        _Row(
          title: text.remindersTitle,
          detail: '${text.remindersDetail} ${text.remindersPro}',
          opens: true,
          onTap: () => Navigator.of(context).pushNamed(Routes.pro),
        ),
      ];
    }
    final blocked = reminders.state == ReminderStatus.blocked;
    return <Widget>[
      _Switch(
        title: text.remindersTitle,
        detail: blocked ? text.remindersBlocked : text.remindersDetail,
        live: blocked,
        on: reminders.state != ReminderStatus.off,
        onChanged: reminders.busy ? null : _remind,
      ),
      if (blocked)
        _Row(
          title: text.permissionOpenSettings,
          opens: true,
          onTap: _app.engine.openSystemSettings,
        ),
    ];
  }

  String? _restoreAnswer(AppText text) => switch (_restored) {
    PurchaseOutcome.bought || PurchaseOutcome.alreadyOwned => text.proOwned,
    PurchaseOutcome.pending => text.proPending,
    PurchaseOutcome.unavailable => text.proNotFound,
    PurchaseOutcome.failed => text.proUnavailable,
    PurchaseOutcome.cancelled || null => null,
  };

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final settings = _app.settings;
    // Leaving halfway could start a new scan while the old one is erased.
    return PopScope(
      canPop: !_erasing,
      child: AbsorbPointer(
        absorbing: _erasing,
        child: Scaffold(
          appBar: AppBar(title: Text(text.settingsTitle)),
          body: SafeArea(
            top: false,
            bottom: false,
            child: ListenableBuilder(
              listenable: Listenable.merge(<Listenable>[
                settings,
                _app.reminders,
                _app.keptPhoto,
              ]),
              builder: (context, _) => ListView(
                padding: EdgeInsets.only(bottom: KitSpace.pageEnd(context)),
                children: KitPageWidth.each(<Widget>[
                  _Heading(text.settingsLanguage),
                  RadioGroup<String>(
                    groupValue: settings.locale?.languageCode ?? '',
                    onChanged: (code) => settings.locale =
                        code == null || code.isEmpty ? null : Locale(code),
                    child: Column(
                      children: <Widget>[
                        _Choice<String>('', text.settingsPhoneLanguage),
                        for (final MapEntry(key: code, value: name)
                            in languages.entries)
                          _Choice<String>(code, name, spoken: Locale(code)),
                      ],
                    ),
                  ),
                  const Divider(),
                  _Heading(text.settingsTextSize),
                  RadioGroup<TextSize>(
                    groupValue: settings.textSize,
                    onChanged: (size) =>
                        settings.textSize = size ?? TextSize.phone,
                    child: Column(
                      children: <Widget>[
                        _Choice<TextSize>(
                          TextSize.phone,
                          text.settingsPhoneSize,
                        ),
                        _Choice<TextSize>(TextSize.large, text.settingsLarge),
                        _Choice<TextSize>(
                          TextSize.largest,
                          text.settingsLargest,
                        ),
                      ],
                    ),
                  ),
                  const Divider(),
                  _Heading(text.settingsNewForwards),
                  ..._reminders(text),
                  _Row(
                    title: text.sourceTitle,
                    detail: text.sourceDetail,
                    opens: true,
                    onTap: () => Navigator.of(context).pushNamed(Routes.source),
                  ),
                  if (_app.keptPhoto.exist) ...<Widget>[
                    const Divider(),
                    _Switch(
                      title: text.settingsKept,
                      detail: text.settingsKeptDetail,
                      live: false,
                      on: _app.keptPhoto.on,
                      onChanged: (on) => _app.keptPhoto.choose(on: on),
                    ),
                  ],
                  const Divider(),
                  _Row(
                    title: text.proTitle,
                    detail: _pro == ProStatus.pro
                        ? text.proOwned
                        : text.proOnce,
                    opens: true,
                    onTap: () => Navigator.of(context).pushNamed(Routes.pro),
                  ),
                  if (_pro != ProStatus.pro)
                    _Row(
                      title: text.proRestore,
                      detail: _restoreAnswer(text),
                      live: true,
                      busy: _restoring,
                      onTap: _restore,
                    ),
                  const Divider(),
                  _Heading(text.settingsAbout),
                  _Row(
                    title: text.howTitle,
                    opens: true,
                    onTap: () => Navigator.of(context).pushNamed(Routes.how),
                  ),
                  _Row(
                    title: text.privacyTitle,
                    opens: true,
                    onTap: () =>
                        Navigator.of(context).pushNamed(Routes.privacy),
                  ),
                  if (Brand.supportEmail.isNotEmpty)
                    _Row(
                      title: text.settingsWrite,
                      detail: Brand.supportEmail,
                      oneWord: true,
                      opens: true,
                      onTap: _write,
                    ),
                  _Row(
                    title: text.settingsLicences,
                    opens: true,
                    onTap: () => showLicensePage(
                      context: context,
                      applicationName: Brand.name,
                      applicationVersion: Brand.version,
                    ),
                  ),
                  _Row(title: text.settingsVersion, detail: Brand.version),
                  const Divider(),
                  _Row(
                    title: text.eraseTitle,
                    detail: text.eraseDetail,
                    busy: _erasing,
                    onTap: _askToErase,
                  ),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.words);

  final String words;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      KitSpace.screen,
      KitSpace.l,
      KitSpace.screen,
      KitSpace.xs,
    ),
    child: KitHeading(
      child: Text(
        words,
        style: KitType.label.copyWith(color: KitColors.of(context).primary),
      ),
    ),
  );
}

class _Choice<T> extends StatelessWidget {
  const _Choice(this.value, this.words, {this.spoken});

  final T value;
  final String words;

  /// The language a screen reader says the words in, when it is not the app's.
  final Locale? spoken;

  @override
  Widget build(BuildContext context) => Semantics(
    localeForSubtree: spoken,
    container: true,
    child: RadioListTile<T>(
      value: value,
      contentPadding: const EdgeInsets.symmetric(horizontal: KitSpace.s),
      title: Text(words, style: KitType.body),
    ),
  );
}

class _Switch extends StatelessWidget {
  const _Switch({
    required this.title,
    required this.detail,
    required this.on,
    required this.live,
    required this.onChanged,
  });

  final String title;
  final String detail;
  final bool on;

  /// Reads [detail] out, because it is news. Elsewhere that would read the
  /// whole page out as soon as it opens.
  final bool live;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = KitColors.of(context);
    return SwitchListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: KitSpace.screen),
      title: Text(title, style: KitType.body.copyWith(color: colors.text)),
      subtitle: Semantics(
        liveRegion: live,
        child: Text(
          detail,
          style: KitType.small.copyWith(color: colors.textMuted),
        ),
      ),
      value: on,
      onChanged: onChanged,
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.title,
    this.detail,
    this.onTap,
    this.opens = false,
    this.busy = false,
    this.live = false,
    this.oneWord = false,
  });

  final String title;
  final String? detail;
  final VoidCallback? onTap;

  /// Leads to another page.
  final bool opens;
  final bool busy;

  /// Reads [detail] out when it appears, because it is an answer.
  final bool live;

  /// [detail] has no space to break at, such as a mail address. Where it does
  /// not fit in large letters, it gets smaller instead of breaking anywhere.
  final bool oneWord;

  @override
  Widget build(BuildContext context) {
    final colors = KitColors.of(context);
    final detail = this.detail;
    final words = detail == null
        ? null
        : Text(detail, style: KitType.small.copyWith(color: colors.textMuted));
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: KitSpace.screen),
      minTileHeight: 56,
      title: Text(title, style: KitType.body.copyWith(color: colors.text)),
      subtitle: words == null
          ? null
          : Semantics(
              liveRegion: live,
              child: oneWord
                  ? FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: words,
                    )
                  : words,
            ),
      trailing: busy
          ? const SizedBox.square(
              dimension: 24,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            )
          : opens
          ? Icon(Icons.chevron_right, color: colors.textMuted)
          : null,
      onTap: busy ? null : onTap,
    );
  }
}
