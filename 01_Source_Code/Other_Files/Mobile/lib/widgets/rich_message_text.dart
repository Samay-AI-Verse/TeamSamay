import 'package:flutter/material.dart';

class RichMessageText extends StatelessWidget {
  final String text;
  final TextStyle style;
  final TextStyle? boldStyle;

  const RichMessageText({
    super.key,
    required this.text,
    required this.style,
    this.boldStyle,
  });

  @override
  Widget build(BuildContext context) {
    final spans = <TextSpan>[];
    final regex = RegExp(r'\*\*(.+?)\*\*');
    int lastEnd = 0;

    for (final match in regex.allMatches(text)) {
      if (match.start > lastEnd) {
        spans.add(TextSpan(text: text.substring(lastEnd, match.start)));
      }
      spans.add(
        TextSpan(
          text: match.group(1),
          style: boldStyle ?? style.copyWith(fontWeight: FontWeight.w700),
        ),
      );
      lastEnd = match.end;
    }

    if (lastEnd < text.length) {
      spans.add(TextSpan(text: text.substring(lastEnd)));
    }

    return RichText(
      text: TextSpan(style: style, children: spans),
    );
  }
}
