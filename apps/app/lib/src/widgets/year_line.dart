import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../l10n/app_text.dart';
import '../app_scope.dart';
import '../state/year_back.dart';
import '../words.dart';

/// One quiet line that opens the year in numbers. Nothing at all when there is
/// too little to tell. It reads the numbers once, so it belongs on the screen
/// only after a search has finished.
class YearLine extends StatefulWidget {
  const YearLine({required this.onOpen, super.key});

  final ValueChanged<YearBack> onOpen;

  @override
  State<YearLine> createState() => _YearLineState();
}

class _YearLineState extends State<YearLine> {
  YearBack? _year;

  @override
  void initState() {
    super.initState();
    unawaited(_read());
  }

  Future<void> _read() async {
    final scope = AppScope.of(context);
    YearBack? year;
    try {
      year = await readYearBack(scope.engine, scope.now());
    } on Exception {
      // The shelves do without.
    }
    if (mounted && year != null) setState(() => _year = year);
  }

  @override
  Widget build(BuildContext context) {
    final year = _year;
    if (year == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: KitSpace.m),
      child: KitArrive(
        child: KitButton(
          label: AppText.of(context).yearTitleOf(year),
          icon: Icons.wb_sunny_outlined,
          kind: KitButtonKind.quiet,
          wide: false,
          onPressed: () => widget.onOpen(year),
        ),
      ),
    );
  }
}
