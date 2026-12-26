class DbTable {
  final String name;

  /// Server estimate; null for views.
  final int? approxRows;

  const DbTable(this.name, this.approxRows);
}
