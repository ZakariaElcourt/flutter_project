import 'package:flutter/material.dart';

/// A deliberately limited, local renderer: no HTML, links or remote assets.
class AssistantMarkdown extends StatelessWidget {
  const AssistantMarkdown(this.source, {super.key});

  final String source;

  static final _inline = RegExp(r'\*\*([^*\n]+)\*\*|`([^`\n]+)`');
  static final _list = RegExp(r'^\s*(?:[-+*]|[0-9]+\.)\s+(.+)$');
  static final _heading = RegExp(r'^#{1,4}\s+(.+)$');
  static final _tableRule = RegExp(
    r'^\s*\|?\s*:?-{3,}:?\s*(?:\|\s*:?-{3,}:?\s*)+\|?\s*$',
  );

  TextSpan _spans(String source) {
    final spans = <TextSpan>[];
    var start = 0;
    for (final match in _inline.allMatches(source)) {
      spans.add(TextSpan(text: source.substring(start, match.start)));
      spans.add(
        TextSpan(
          text: match.group(1) ?? match.group(2),
          style: match.group(1) != null
              ? const TextStyle(fontWeight: FontWeight.w700)
              : const TextStyle(fontFamily: 'monospace'),
        ),
      );
      start = match.end;
    }
    spans.add(TextSpan(text: source.substring(start)));
    return TextSpan(children: spans);
  }

  Widget _text(String text, {TextStyle? style}) => _inline.hasMatch(text)
      ? SelectableText.rich(_spans(text), style: style)
      : SelectableText(text, style: style);

  List<String> _cells(String line) => line
      .trim()
      .replaceFirst(RegExp(r'^\|'), '')
      .replaceFirst(RegExp(r'\|$'), '')
      .split('|')
      .map((cell) => cell.trim())
      .toList();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final lines = source.replaceAll('\r\n', '\n').split('\n');
    final blocks = <Widget>[];
    for (var i = 0; i < lines.length; i++) {
      final line = lines[i];
      if (line.trim().startsWith('```')) {
        final code = <String>[];
        while (++i < lines.length && !lines[i].trim().startsWith('```')) {
          code.add(lines[i]);
        }
        blocks.add(
          Container(
            key: const ValueKey('assistant-markdown-code'),
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: colors.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(10),
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SelectableText(
                code.join('\n'),
                style: theme.textTheme.bodySmall?.copyWith(
                  fontFamily: 'monospace',
                ),
              ),
            ),
          ),
        );
      } else if (i + 1 < lines.length &&
          line.contains('|') &&
          _tableRule.hasMatch(lines[i + 1])) {
        final header = _cells(line);
        final rows = <List<String>>[];
        i++;
        while (i + 1 < lines.length &&
            lines[i + 1].contains('|') &&
            rows.length < 32) {
          final next = _cells(lines[i + 1]);
          if (next.length != header.length) break;
          rows.add(next);
          i++;
        }
        if (header.length > 10) {
          blocks.add(
            _text([line, ...rows.map((row) => row.join(' | '))].join('\n')),
          );
          continue;
        }
        blocks.add(
          SingleChildScrollView(
            key: const ValueKey('assistant-markdown-table'),
            scrollDirection: Axis.horizontal,
            child: DataTable(
              headingRowHeight: 36,
              dataRowMinHeight: 36,
              dataRowMaxHeight: 100,
              horizontalMargin: 12,
              columnSpacing: 16,
              columns: [
                for (final cell in header) DataColumn(label: _text(cell)),
              ],
              rows: [
                for (final row in rows)
                  DataRow(
                    cells: [
                      for (final cell in row)
                        DataCell(
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 180),
                            child: _text(
                              cell,
                              style: theme.textTheme.bodySmall,
                            ),
                          ),
                        ),
                    ],
                  ),
              ],
            ),
          ),
        );
      } else if (_heading.firstMatch(line) case final heading?) {
        blocks.add(_text(heading.group(1)!, style: theme.textTheme.titleSmall));
      } else if (_list.firstMatch(line) case final item?) {
        blocks.add(
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                line.trim().split(RegExp(r'\s+')).first.endsWith('.')
                    ? line.trim().split(RegExp(r'\s+')).first
                    : '•',
              ),
              const SizedBox(width: 8),
              Expanded(child: _text(item.group(1)!)),
            ],
          ),
        );
      } else if (line.isNotEmpty) {
        blocks.add(_text(line));
      } else if (blocks.isNotEmpty) {
        blocks.add(const SizedBox(height: 3));
      }
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final block in blocks)
          Padding(padding: const EdgeInsets.only(bottom: 4), child: block),
      ],
    );
  }
}
