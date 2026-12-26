import 'package:flutter/widgets.dart';

/// Words that may change, with room for the longest they can become. So
/// nothing below them moves when a number grows and they take another line.
class KitRoom extends StatelessWidget {
  const KitRoom(
    this.words, {
    super.key,
    required this.room,
    this.style,
    this.textAlign,
  });

  final String words;

  /// The longest words that can stand here. They are never seen or read out.
  final List<String> room;
  final TextStyle? style;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) {
    Widget text(String words) =>
        Text(words, style: style, textAlign: textAlign);
    if (room.isEmpty) return text(words);
    return IndexedStack(
      alignment: switch (textAlign) {
        TextAlign.center => Alignment.center,
        TextAlign.start => AlignmentDirectional.centerStart,
        _ => AlignmentDirectional.topStart,
      },
      children: <Widget>[text(words), for (final other in room) text(other)],
    );
  }
}
