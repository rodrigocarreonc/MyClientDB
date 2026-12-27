import 'dart:math';

import 'package:flutter/material.dart';
import 'package:myclientdb/model/query_result.dart';
import 'package:myclientdb/view/app_colors.dart';

/// Rows of a query, scrollable both ways, with the header always visible.
class ResultsTable extends StatefulWidget {
  final QueryResult result;
  const ResultsTable({super.key, required this.result});

  @override
  State<ResultsTable> createState() => _ResultsTableState();
}

class _ResultsTableState extends State<ResultsTable> {
  final _horizontal = ScrollController();
  final _vertical = ScrollController();

  static const _style = TextStyle(
    fontFamily: 'monospace',
    fontFamilyFallback: ['Menlo'],
    fontSize: 13,
    // The theme adds some, which would not match the measured widths.
    letterSpacing: 0,
    color: AppColors.text,
  );
  static const _maxChars = 40;

  @override
  void dispose() {
    _horizontal.dispose();
    _vertical.dispose();
    super.dispose();
  }

  /// Fixed widths let the list build only the rows on screen.
  List<double> _columnWidths(TextScaler scaler) {
    final painter = TextPainter(
      text: TextSpan(text: 'M', style: _style.copyWith(fontWeight: FontWeight.w600)),
      textDirection: TextDirection.ltr,
      textScaler: scaler,
    )..layout();
    final charWidth = painter.width;
    painter.dispose();
    return [
      for (final (i, name) in widget.result.columns.indexed)
        widget.result.rows
                    .fold(name.length, (n, row) => max(n, (row[i] ?? 'NULL').length))
                    .clamp(4, _maxChars) *
                charWidth +
            26,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    final widths = _columnWidths(scaler);
    final rowHeight = scaler.scale(13) + 28;
    final rows = widget.result.rows;

    return Scrollbar(
      controller: _vertical,
      // The vertical list is nested inside the horizontal scroll.
      notificationPredicate: (notification) => notification.depth == 1,
      child: Scrollbar(
        controller: _horizontal,
        thumbVisibility: true,
        child: SingleChildScrollView(
          controller: _horizontal,
          scrollDirection: Axis.horizontal,
          child: SizedBox(
            width: widths.fold<double>(0, (sum, width) => sum + width),
            child: Column(
              children: [
                SizedBox(
                  height: rowHeight,
                  child: _buildRow(widths, widget.result.columns, header: true),
                ),
                Expanded(
                  child: ListView.builder(
                    controller: _vertical,
                    padding: EdgeInsets.zero,
                    itemExtent: rowHeight,
                    itemCount: rows.length,
                    itemBuilder: (context, i) => _buildRow(widths, rows[i]),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRow(
    List<double> widths,
    List<String?> values, {
    bool header = false,
  }) => Row(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final (i, value) in values.indexed)
        Container(
          width: widths[i],
          padding: const EdgeInsets.symmetric(horizontal: 12),
          alignment: Alignment.centerLeft,
          decoration: BoxDecoration(
            color: header ? Colors.white : AppColors.background,
            border: const Border(
              right: BorderSide(color: AppColors.border),
              bottom: BorderSide(color: AppColors.border),
            ),
          ),
          child: Text(
            value ?? 'NULL',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: header
                ? _style.copyWith(fontWeight: FontWeight.w600)
                : value == null
                ? _style.copyWith(color: AppColors.muted, fontStyle: FontStyle.italic)
                : i == 0
                ? _style.copyWith(color: AppColors.blue)
                : _style,
          ),
        ),
    ],
  );
}
