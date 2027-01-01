import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../l10n/app_text.dart';
import '../app_scope.dart';
import '../routes.dart';
import '../state/more_like_these.dart';
import '../state/review_controller.dart';
import '../words.dart';

/// "118 more may be festival cards or wishes. Have a look". Opens Take a look
/// at just that group, and ticks nothing (B83).
class MoreLikeTheseLine extends StatefulWidget {
  const MoreLikeTheseLine(this.more, {this.leaves = false, super.key});

  final MoreLikeThese more;

  /// The page with this line is over once the person goes on.
  final bool leaves;

  @override
  State<MoreLikeTheseLine> createState() => _MoreLikeTheseLineState();
}

class _MoreLikeTheseLineState extends State<MoreLikeTheseLine> {
  /// The last number that was shown. It keeps the room when the line goes, so
  /// that nothing below moves under a finger.
  int _last = 0;

  Future<void> _open() async {
    final navigator = Navigator.of(context);
    final scan = AppScope.of(context).scan;
    final look = widget.more.look;
    await (widget.leaves
        ? navigator.pushReplacementNamed(Routes.review, arguments: look)
        : navigator.pushNamed(Routes.review, arguments: look));
    // Images may have been moved there. The shelves below do not hear of it,
    // because the page they had opened is another one.
    unawaited(scan.comeBack());
    if (mounted) unawaited(widget.more.read());
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.more,
    builder: (context, _) {
      final count = widget.more.count;
      if (count > 0) _last = count;
      if (_last == 0) return const SizedBox.shrink();
      final text = AppText.of(context);
      final number = text.number(_last);
      final line = switch (widget.more.look) {
        LookGroup.greetings => text.moreGoodMornings,
        LookGroup.sayings => text.moreQuotes,
        _ => text.moreFestivals,
      };
      return Visibility(
        visible: count > 0,
        maintainSize: true,
        maintainAnimation: true,
        maintainState: true,
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          heightFactor: 1,
          child: KitButton(
            label: line(number),
            icon: Icons.visibility_outlined,
            // The number can change while it stands here.
            room: <String>[line(number.replaceAll(RegExp('[0-9]'), '8'))],
            kind: KitButtonKind.quiet,
            wide: false,
            onPressed: () => unawaited(_open()),
          ),
        ),
      );
    },
  );
}
