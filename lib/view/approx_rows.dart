/// 45 -> "~45", 1234 -> "~1.2k", 8400000 -> "~8.4M".
String approxRows(int rows) {
  if (rows < 1000) return '~$rows';
  var value = rows.toDouble();
  for (final unit in ['k', 'M']) {
    value /= 1000;
    final text = _short(value);
    // 999950 rounds to 1000.0k, which reads better as 1M.
    if (double.parse(text) < 1000) return '~$text$unit';
  }
  return '~${_short(value / 1000)}B';
}

String _short(double value) =>
    value.toStringAsFixed(1).replaceFirst(RegExp(r'\.0$'), '');
