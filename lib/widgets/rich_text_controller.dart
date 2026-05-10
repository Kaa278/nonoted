import 'package:flutter/material.dart';

class RichTextController extends TextEditingController {
  final TextStyle defaultStyle;
  String? _searchQuery;

  String? get searchQuery => _searchQuery;
  set searchQuery(String? value) {
    if (_searchQuery != value) {
      _searchQuery = value;
      notifyListeners();
    }
  }

  RichTextController({
    super.text,
    required this.defaultStyle,
    String? searchQuery,
  }) : _searchQuery = searchQuery;

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) {
    final text = this.text;
    if (text.isEmpty) {
      return TextSpan(text: '', style: style);
    }

    final List<TextSpan> children = [];
    final baseStyle = style ?? defaultStyle;

    // Process line by line for bullet support
    final lines = text.split('\n');
    for (int i = 0; i < lines.length; i++) {
      final line = lines[i];
      final isLastLine = i == lines.length - 1;

      if (line.startsWith('- ')) {
        // Bullet marker logic
        final markerStyle = baseStyle.copyWith(
          fontWeight: FontWeight.w900,
          color: baseStyle.color?.withOpacity(0.7),
        );

        // Near-invisible '-' marker
        children.add(TextSpan(
          text: '-',
          style: baseStyle.copyWith(color: Colors.transparent, fontSize: 0.01),
        ));

        // Visual bullet '  •   '
        children.add(TextSpan(text: '  •   ', style: markerStyle));

        // Process the rest of the line for inline formatting (bold/italic)
        children.add(_processInlineFormatting(line.substring(2), baseStyle));
      } else {
        // Normal line with inline formatting
        children.add(_processInlineFormatting(line, baseStyle));
      }

      if (!isLastLine) {
        children.add(TextSpan(text: '\n', style: baseStyle));
      }
    }

    return TextSpan(style: baseStyle, children: children);
  }

  TextSpan _processInlineFormatting(String text, TextStyle baseStyle) {
    if (text.isEmpty) return const TextSpan(text: '');

    final List<TextSpan> children = [];
    final regex = RegExp(r'(\*\*.*?\*\*)|(\*.*?\*)');

    text.splitMapJoin(
      regex,
      onMatch: (Match match) {
        final matchText = match[0]!;
        final bool isDouble = matchText.startsWith('**');
        final String marker = isDouble ? '**' : '*';
        final String content = matchText.substring(
            marker.length, matchText.length - marker.length);

        final markerStyle = baseStyle.copyWith(
          color: Colors.transparent,
          fontSize: 0.01,
        );
        final contentStyle = baseStyle.copyWith(
          fontWeight: isDouble ? FontWeight.bold : FontWeight.normal,
          fontStyle: isDouble ? FontStyle.normal : FontStyle.italic,
        );

        children.add(TextSpan(text: marker, style: markerStyle));
        children.addAll(_highlightSearch(content, contentStyle));
        children.add(TextSpan(text: marker, style: markerStyle));
        return '';
      },
      onNonMatch: (String nonMatch) {
        children.addAll(_highlightSearch(nonMatch, baseStyle));
        return '';
      },
    );

    return TextSpan(children: children);
  }

  List<TextSpan> _highlightSearch(String text, TextStyle style) {
    if (searchQuery == null || searchQuery!.isEmpty || text.isEmpty) {
      return [TextSpan(text: text, style: style)];
    }

    final query = searchQuery!.toLowerCase();
    final lowerText = text.toLowerCase();

    final List<TextSpan> spans = [];
    int start = 0;
    while (true) {
      final index = lowerText.indexOf(query, start);
      if (index == -1) {
        if (start < text.length) {
          spans.add(TextSpan(text: text.substring(start), style: style));
        }
        break;
      }

      if (index > start) {
        spans.add(TextSpan(text: text.substring(start, index), style: style));
      }

      spans.add(TextSpan(
        text: text.substring(index, index + query.length),
        style: style.copyWith(
          backgroundColor: Colors.yellow.withOpacity(0.5),
          fontWeight: FontWeight.bold,
        ),
      ));

      start = index + query.length;
    }

    return spans;
  }
}
