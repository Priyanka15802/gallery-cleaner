import 'package:material_ui/material_ui.dart';

/// An icon in front of a text. It grows with the text and stands in the middle
/// of its first line.
class LineIcon extends StatelessWidget {
  const LineIcon(this.icon, {required this.beside, this.color, super.key});

  final IconData icon;

  /// The style of the text.
  final TextStyle beside;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    final line = scaler.scale(beside.fontSize!) * beside.height!;
    return SizedBox(
      height: line,
      child: Icon(icon, size: scaler.scale(22), color: color),
    );
  }
}
