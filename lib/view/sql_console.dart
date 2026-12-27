import 'dart:math';

import 'package:flutter/material.dart';
import 'package:myclientdb/model/db_connection.dart';
import 'package:myclientdb/model/mysql_service.dart';
import 'package:myclientdb/model/sql_text.dart';
import 'package:myclientdb/view/app_colors.dart';
import 'package:myclientdb/view/results_table.dart';
import 'package:myclientdb/view/shared_widgets.dart';
import 'package:myclientdb/view/sql_editor.dart';
import 'package:myclientdb/viewmodel/explorer_viewmodel.dart';

const _gap = 8.0;

/// Width to add to each item so that one is clearly cut at the edge of the
/// screen, which shows that the bar scrolls.
double _peekingExtra(List<double> widths, double available) {
  var start = 0.0;
  for (final (i, width) in widths.indexed) {
    if (start + width > available) {
      final visible = (available - start) / width;
      if (visible >= 0.25 && visible <= 0.75) return 0;
      // Almost whole: push it out to its half.
      if (visible > 0.75) return i == 0 ? 0 : (visible - 0.5) * width / i;
      // Barely visible: push out the previous one instead.
      if (i < 2) return 0;
      final previous = widths[i - 1];
      return (available - (start - _gap - previous / 2)) / (i - 1);
    }
    start += width + _gap;
  }
  return 0;
}

/// Writes and runs SQL on the connection of [viewModel].
class SqlConsole extends StatefulWidget {
  final ExplorerViewModel viewModel;
  final SqlController controller;

  /// While typing, the editor takes the place of the results.
  final bool keyboardOpen;
  const SqlConsole({
    super.key,
    required this.viewModel,
    required this.controller,
    required this.keyboardOpen,
  });

  @override
  State<SqlConsole> createState() => _SqlConsoleState();
}

class _SqlConsoleState extends State<SqlConsole> {
  SqlController get _controller => widget.controller;
  final _focusNode = FocusNode();

  AppColors get _colors => AppColors.of(context);

  // Takes the context so dialogs and sheets follow a theme change too.
  static TextStyle _codeStyle(BuildContext context) => TextStyle(
    fontFamily: 'monospace',
    fontFamilyFallback: ['Menlo'],
    fontSize: 13,
    letterSpacing: 0,
    color: AppColors.of(context).text,
  );
  static const _snippets = [
    'SELECT', 'FROM', 'WHERE', '*', ';', '=', "'", '(', ')', ',', '%', '`',
    'AND', 'ORDER BY', 'LIMIT',
  ];

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  Future<void> _execute() async {
    _focusNode.unfocus();
    final sql = _controller.text;
    final needsConfirmation =
        widget.viewModel.connection.environment == Environment.production &&
        bareSql(sql).isNotEmpty &&
        !isReadOnly(sql);
    if (needsConfirmation && !await _confirm(sql)) return;
    if (mounted) widget.viewModel.runQuery(sql);
  }

  Future<bool> _confirm(String sql) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Ejecutar en Producción?'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Esta sentencia puede modificar datos en '
                '"${widget.viewModel.connection.label}":',
              ),
              const SizedBox(height: 12),
              Text(sql.trim(), style: _codeStyle(context)),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.of(context).red),
            child: const Text('Sí, ejecutar'),
          ),
        ],
      ),
    );
    return confirmed ?? false;
  }

  Future<void> _showHistory() async {
    List<String> entries;
    try {
      entries = await widget.viewModel.history();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No se pudo leer el historial: $e')),
      );
      return;
    }
    if (!mounted) return;
    final sql = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => entries.isEmpty
          ? const SizedBox(
              height: 160,
              child: Center(child: Text('Aún no has ejecutado consultas')),
            )
          : ListView(
              children: [
                for (final entry in entries)
                  ListTile(
                    title: Text(
                      entry,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: _codeStyle(context),
                    ),
                    onTap: () => Navigator.pop(context, entry),
                  ),
              ],
            ),
    );
    if (sql != null && mounted) {
      _controller.replaceAll(sql);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: _buildAppBar(),
    body: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          flex: 4,
          child: ColoredBox(
            color: _colors.surface,
            child: SqlEditor(controller: _controller, focusNode: _focusNode),
          ),
        ),
        _buildSnippets(),
        if (!widget.keyboardOpen) ...[
          _buildStatus(),
          Expanded(flex: 5, child: _buildResults()),
        ],
      ],
    ),
  );

  AppBar _buildAppBar() => AppBar(
    automaticallyImplyLeading: false,
    toolbarHeight: 64,
    titleSpacing: 16,
    centerTitle: false,
    scrolledUnderElevation: 0,
    shape: Border(bottom: BorderSide(color: _colors.border)),
    flexibleSpace: EnvironmentStrip(widget.viewModel.connection.environment),
    title: Row(
      children: [
        Flexible(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              border: Border.all(color: _colors.border),
              borderRadius: BorderRadius.circular(5),
            ),
            child: Text(
              widget.viewModel.database ?? 'Sin base',
              overflow: TextOverflow.ellipsis,
              style: _codeStyle(context),
            ),
          ),
        ),
        IconButton(
          tooltip: 'Historial',
          onPressed: _showHistory,
          icon: Icon(Icons.schedule, size: 20, color: _colors.muted),
        ),
      ],
    ),
    actions: [
      Padding(
        padding: const EdgeInsets.only(right: 16),
        child: FilledButton.icon(
          onPressed: widget.viewModel.isLoading ? null : _execute,
          style: FilledButton.styleFrom(
            backgroundColor: _colors.green,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
          icon: const Icon(Icons.play_arrow, size: 20),
          label: const Text('Ejecutar'),
        ),
      ),
    ],
  );

  /// Matching tables while typing one, then the usual snippets.
  Widget _buildSnippets() => Container(
    decoration: BoxDecoration(
      border: Border.symmetric(horizontal: BorderSide(color: _colors.border)),
    ),
    child: LayoutBuilder(
      builder: (context, constraints) => ListenableBuilder(
        listenable: _controller,
        builder: (context, _) {
          const margin = 10.0;
          final charWidth = codeCharWidth(
            _codeStyle(context),
            MediaQuery.textScalerOf(context),
          );
          final tables = _controller.suggestTables(widget.viewModel.tables);
          final items = [
            for (final table in tables)
              (
                text: table,
                isTable: true,
                width: table.length * charWidth + 48,
                onPressed: () => _controller.completeTable(table),
              ),
            for (final snippet in _snippets)
              (
                text: snippet,
                isTable: false,
                width: max(36.0, snippet.length * charWidth + 24),
                onPressed: () => _controller.insert(snippet),
              ),
          ];
          final extra = _peekingExtra([
            for (final item in items) item.width,
          ], constraints.maxWidth - margin);
          return SingleChildScrollView(
            // Back to the start when suggestions appear, so they are seen.
            key: ValueKey(tables.isEmpty),
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: margin, vertical: 6),
            child: Row(
              spacing: _gap,
              children: [
                for (final item in items)
                  SizedBox(
                    width: item.width + extra,
                    child: _buildSnippet(item.text, item.onPressed, item.isTable),
                  ),
              ],
            ),
          );
        },
      ),
    ),
  );

  Widget _buildSnippet(String text, VoidCallback onPressed, bool isTable) =>
      OutlinedButton.icon(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(36, 36),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          visualDensity: VisualDensity.standard,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          backgroundColor: _colors.surface,
          foregroundColor: isTable
              ? _colors.green
              : text.length > 1
              ? _colors.blue
              : _colors.text,
          side: BorderSide(color: isTable ? _colors.green : _colors.border),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
          textStyle: _codeStyle(context),
        ),
        icon: isTable ? const Icon(Icons.table_chart_outlined, size: 16) : null,
        label: Text(text, maxLines: 1, softWrap: false),
      );

  Widget _buildStatus() {
    final viewModel = widget.viewModel;
    final result = viewModel.queryResult;
    final (icon, text, badge, color) = viewModel.isRunningQuery
        ? (Icons.hourglass_empty, 'Ejecutando...', '', _colors.muted)
        : viewModel.queryError != null
        ? (Icons.close, 'La consulta falló', 'ERROR', _colors.red)
        : result != null
        ? (Icons.check, '${_summary(viewModel)} en ${result.elapsedMs} ms', 'OK', _colors.green)
        : (Icons.terminal, 'Escribe una consulta y ejecútala', '', _colors.muted);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: _colors.border)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 4),
          Expanded(
            child: Text(
              text,
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: color),
            ),
          ),
          Text(badge, style: _codeStyle(context).copyWith(fontSize: 12, color: color)),
        ],
      ),
    );
  }

  String _summary(ExplorerViewModel viewModel) {
    final result = viewModel.queryResult!;
    if (result.columns.isEmpty) {
      return result.affectedRows == 1
          ? '1 fila afectada'
          : '${result.affectedRows} filas afectadas';
    }
    return switch (result.rows.length) {
      1 => '1 fila',
      MysqlSession.maxRows => 'Primeras ${MysqlSession.maxRows} filas',
      final count => '$count filas',
    };
  }

  Widget _buildResults() {
    final viewModel = widget.viewModel;
    if (viewModel.isRunningQuery) {
      return const Center(child: CircularProgressIndicator());
    }
    if (viewModel.queryError != null) {
      return SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: SizedBox(
          width: double.infinity,
          child: SelectableText(
            viewModel.queryError!,
            style: _codeStyle(context).copyWith(color: _colors.red),
          ),
        ),
      );
    }
    final result = viewModel.queryResult;
    if (result == null || result.columns.isEmpty) return const SizedBox.shrink();
    return ResultsTable(key: ObjectKey(result), result: result);
  }
}
