import 'package:flutter/material.dart';
import 'package:myclientdb/model/sql_text.dart';
import 'package:myclientdb/view/app_colors.dart';

const _keywords = {
  'ADD', 'ALL', 'ALTER', 'AND', 'AS', 'ASC', 'BETWEEN', 'BY', 'CASE', 'CREATE',
  'CROSS', 'DATABASE', 'DEFAULT', 'DELETE', 'DESC', 'DESCRIBE', 'DISTINCT',
  'DROP', 'ELSE', 'END', 'EXISTS', 'EXPLAIN', 'FOREIGN', 'FROM', 'GROUP',
  'HAVING', 'IN', 'INDEX', 'INNER', 'INSERT', 'INTO', 'IS', 'JOIN', 'KEY',
  'LEFT', 'LIKE', 'LIMIT', 'NOT', 'NULL', 'OFFSET', 'ON', 'OR', 'ORDER',
  'OUTER', 'PRIMARY', 'REFERENCES', 'REPLACE', 'RIGHT', 'SELECT', 'SET',
  'SHOW', 'TABLE', 'TABLES', 'THEN', 'TRUNCATE', 'UNION', 'UNIQUE', 'UPDATE',
  'USE', 'USING', 'VALUES', 'VIEW', 'WHEN', 'WHERE', 'WITH',
};

/// Reserved words that are not highlighted but are likely table names.
const _reservedNames = {
  'CHECK', 'COLUMN', 'CONDITION', 'FUNCTION', 'GROUPS', 'INTERVAL', 'KEYS',
  'OPTION', 'RANGE', 'RANK', 'READ', 'ROW', 'ROWS', 'SYSTEM', 'TRIGGER',
  'USAGE', 'WINDOW', 'WRITE',
};

/// [name] as it must be written in SQL, quoted only if it needs to be.
String sqlName(String name) {
  final upper = name.toUpperCase();
  final isPlain =
      RegExp(r'^[A-Za-z_]\w*$').hasMatch(name) &&
      !_keywords.contains(upper) &&
      !_reservedNames.contains(upper);
  return isPlain ? name : '`${name.replaceAll('`', '``')}`';
}

/// A table name about to be typed, or half typed, right before the cursor.
final _tableName = RegExp(
  r'\b(?:from|join|update|into|table|describe)\s+(`?)([\w$]*)$',
  caseSensitive: false,
);

/// Colors the SQL while it is being typed.
class SqlController extends TextEditingController {
  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) {
    final colors = AppColors.of(context);
    final spans = <TextSpan>[];
    var end = 0;
    for (final token in sqlToken.allMatches(text)) {
      spans.add(TextSpan(text: text.substring(end, token.start)));
      spans.add(TextSpan(text: token[0], style: _styleOf(token, colors)));
      end = token.end;
    }
    spans.add(TextSpan(text: text.substring(end)));
    return TextSpan(style: style, children: spans);
  }

  TextStyle? _styleOf(RegExpMatch token, AppColors colors) {
    if (token.namedGroup('comment') != null) {
      return TextStyle(color: colors.muted);
    }
    if (token.namedGroup('string') != null) {
      return TextStyle(color: colors.green);
    }
    if (token.namedGroup('number') != null) {
      return TextStyle(color: colors.blue);
    }
    return _keywords.contains(token[0]!.toUpperCase())
        ? TextStyle(color: colors.red, fontWeight: FontWeight.w600)
        : null;
  }

  RegExpMatch? get _typedTable {
    if (!selection.isValid || !selection.isCollapsed) return null;
    // In the middle of a word there is nothing to complete.
    if (selection.textAfter(text).startsWith(RegExp(r'\w'))) return null;
    return _tableName.firstMatch(selection.textBefore(text));
  }

  /// The [tables] that match the name being typed, best matches first.
  List<String> suggestTables(List<String> tables) {
    final typed = _typedTable?[2]!.toLowerCase();
    if (typed == null) return const [];
    final starting = <String>[];
    final containing = <String>[];
    for (final table in tables) {
      final name = table.toLowerCase();
      if (name == typed) continue;
      if (name.startsWith(typed)) {
        starting.add(table);
      } else if (name.contains(typed)) {
        containing.add(table);
      }
    }
    return [...starting, ...containing].take(20).toList();
  }

  /// Replaces the name being typed with [table].
  void completeTable(String table) {
    final typed = _typedTable;
    if (typed == null) return;
    final name = sqlName(table);
    final start = typed.end - typed[1]!.length - typed[2]!.length;
    final after = selection.textAfter(text);
    final added = after.startsWith(RegExp(r'\s')) ? name : '$name ';
    value = TextEditingValue(
      text: '${text.substring(0, start)}$added$after',
      selection: TextSelection.collapsed(offset: start + added.length),
    );
  }

  void replaceAll(String sql) => value = TextEditingValue(
    text: sql,
    selection: TextSelection.collapsed(offset: sql.length),
  );

  /// Types [snippet] at the cursor; words are kept apart by spaces.
  void insert(String snippet) {
    final range = selection.isValid
        ? selection
        : TextSelection.collapsed(offset: text.length);
    final before = range.textBefore(text);
    final isWord = RegExp(r'^\w').hasMatch(snippet);
    final needsSpace = isWord && RegExp(r'\S$').hasMatch(before);
    final added = '${needsSpace ? ' ' : ''}$snippet${isWord ? ' ' : ''}';
    value = TextEditingValue(
      text: '$before$added${range.textAfter(text)}',
      selection: TextSelection.collapsed(offset: before.length + added.length),
    );
  }
}

/// Text field with line numbers. Long lines scroll instead of wrapping, so
/// the numbers always match.
class SqlEditor extends StatelessWidget {
  final SqlController controller;
  final FocusNode focusNode;
  const SqlEditor({super.key, required this.controller, required this.focusNode});

  static const _gutterWidth = 44.0;
  static const _padding = 12.0;
  static const _style = TextStyle(
    fontFamily: 'monospace',
    fontFamilyFallback: ['Menlo'],
    fontSize: 14,
    height: 1.7,
  );
  // Same height for every line, whatever characters it has.
  static final _strut = StrutStyle.fromTextStyle(_style, forceStrutHeight: true);

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final colors = AppColors.of(context);
      final lineHeight = MediaQuery.textScalerOf(context).scale(14) * 1.7;
      // Fills the space, so that tapping anywhere starts typing.
      final minLines = ((constraints.maxHeight - 2 * _padding) / lineHeight).floor();
      return SingleChildScrollView(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: _gutterWidth,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: _padding),
                child: ExcludeSemantics(
                  child: ListenableBuilder(
                    listenable: controller,
                    builder: (context, _) => Text(
                      [
                        for (var i = 1; i <= '\n'.allMatches(controller.text).length + 1; i++) i,
                      ].join('\n'),
                      textAlign: TextAlign.center,
                      style: _style.copyWith(color: colors.text),
                      strutStyle: _strut,
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  border: Border(left: BorderSide(color: colors.border)),
                ),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minWidth: constraints.maxWidth - _gutterWidth - 1,
                    ),
                    child: IntrinsicWidth(
                      child: _buildField(colors, minLines < 1 ? 1 : minLines),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    },
  );

  Widget _buildField(AppColors colors, int minLines) => Semantics(
    label: 'Consulta SQL',
    child: TextField(
      controller: controller,
      focusNode: focusNode,
      minLines: minLines,
      maxLines: null,
      scrollPhysics: const NeverScrollableScrollPhysics(),
      keyboardType: TextInputType.multiline,
      autocorrect: false,
      enableSuggestions: false,
      // Typographic quotes and dashes are not valid SQL.
      smartQuotesType: SmartQuotesType.disabled,
      smartDashesType: SmartDashesType.disabled,
      style: _style.copyWith(color: colors.text),
      strutStyle: _strut,
      decoration: const InputDecoration(
        border: InputBorder.none,
        isCollapsed: true,
        contentPadding: EdgeInsets.all(_padding),
      ),
    ),
  );
}
