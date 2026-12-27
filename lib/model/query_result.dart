class QueryResult {
  /// Empty when the statement returns no rows, such as an UPDATE.
  final List<String> columns;
  final List<List<String?>> rows;
  final int affectedRows;
  final int elapsedMs;

  const QueryResult({
    this.columns = const [],
    this.rows = const [],
    this.affectedRows = 0,
    required this.elapsedMs,
  });
}
