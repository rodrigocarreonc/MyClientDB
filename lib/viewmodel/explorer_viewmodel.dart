import 'package:flutter/foundation.dart';
import 'package:myclientdb/model/connection_storage.dart';
import 'package:myclientdb/model/db_connection.dart';
import 'package:myclientdb/model/mysql_service.dart';
import 'package:myclientdb/model/query_result.dart';
import 'package:myclientdb/model/sql_text.dart';
import 'package:myclientdb/viewmodel/connection_viewmodel.dart';
import 'package:mysql_client/exception.dart';

/// Keeps a connection open to browse its tables and run queries.
class ExplorerViewModel extends ChangeNotifier {
  final DbConnection connection;
  final MysqlService _mysqlService;
  final ConnectionStorage _storage;
  final VoidCallback _onConnected;
  ExplorerViewModel(
    this.connection,
    this._mysqlService,
    this._storage,
    this._onConnected,
  );

  /// The connection handles one thing at a time: true while it is busy.
  bool isLoading = false;
  String? errorMessage;

  /// Time taken to connect; null while disconnected.
  int? latencyMs;
  List<String> databases = [];
  late String? database = connection.database.isEmpty ? null : connection.database;
  List<String> tables = [];

  bool isRunningQuery = false;
  QueryResult? queryResult;
  String? queryError;

  static const _maxHistory = 50;
  List<String>? _history;
  MysqlSession? _session;

  /// Whether reopening the session would lose something the user left in it.
  bool _sessionChanged = false;
  bool _disposed = false;

  /// Also reconnects after an error, keeping the selected database.
  Future<void> connect() => _run(() async {
    await _session?.close();
    _session = null;
    await _open();
    databases = await _session!.databases();
    if (!databases.contains(database)) database = null;
    await _enterDatabase();
  });

  Future<void> selectDatabase(String name) => _run(() async {
    await _ensureOpen();
    database = name;
    return _enterDatabase();
  });

  /// Reopens the session if it was lost, as phones close the connections of
  /// apps in the background. Returns whether it had to.
  Future<bool> _ensureOpen() async {
    if (_session != null && errorMessage == null) {
      if (await _session!.isAlive()) return false;
      // Going on would, for example, run half a transaction without the rest.
      if (_sessionChanged) throw SessionLostException();
    }
    await _session?.close();
    _session = null;
    await _open();
    if (database != null) await _session!.useDatabase(database!);
    return true;
  }

  Future<void> _open() async {
    final stopwatch = Stopwatch()..start();
    _session = await _mysqlService.open(connection);
    latencyMs = stopwatch.elapsedMilliseconds;
    errorMessage = null;
    _sessionChanged = false;
    _onConnected();
  }

  Future<void> _enterDatabase() async {
    tables = [];
    if (database == null) return;
    await _session!.useDatabase(database!);
    tables = await _session!.tables(database!);
  }

  /// Reads everything again after a query that may have changed it.
  Future<void> _refresh() async {
    databases = await _session!.databases();
    database = await _session!.currentDatabase();
    tables = database == null ? [] : await _session!.tables(database!);
  }

  Future<void> _run(Future<void> Function() action) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();
    try {
      await action();
    } catch (e) {
      errorMessage = describeConnectionError(e);
      latencyMs = null;
    }
    await _finish();
  }

  Future<void> _finish() async {
    isLoading = false;
    // The screen was closed meanwhile: dispose left the session to us.
    if (_disposed) {
      await _session?.close();
      return;
    }
    notifyListeners();
  }

  Future<void> runQuery(String sql) async {
    if (isLoading || bareSql(sql).isEmpty) return;
    queryResult = null;
    queryError = null;
    if (hasMultipleStatements(sql)) {
      // The library would mix up the answers of the following queries.
      queryError = 'Ejecuta una sola sentencia a la vez.';
      notifyListeners();
      return;
    }

    isLoading = isRunningQuery = true;
    notifyListeners();
    await remember(sql.trim());
    var reconnected = false;
    try {
      reconnected = await _ensureOpen();
      if (changesSession(sql)) _sessionChanged = true;
      queryResult = await _session!.execute(sql);
    } on MySQLServerException catch (e) {
      queryError = '${e.message} (${e.errorCode})';
    } catch (e) {
      // Anything but an answer from the server leaves the connection unusable.
      queryError = _describeQueryError(e);
      errorMessage = describeConnectionError(e);
      latencyMs = null;
    }
    isRunningQuery = false;
    if (!_disposed && queryResult != null && (reconnected || changesSchema(sql))) {
      return _run(_refresh);
    }
    await _finish();
  }

  String _describeQueryError(Object error) => switch (error) {
    QueryTimeoutException() =>
      'La consulta tardó demasiado. Puede seguir ejecutándose en el servidor.',
    FormatException() =>
      'El resultado tiene datos binarios que no se pueden mostrar. '
          'Usa HEX(columna) para verlos.',
    _ => describeConnectionError(error),
  };

  /// Most recent first.
  Future<List<String>> history() async =>
      _history ??= await _storage.loadHistory(connection.id);

  /// Puts [sql] first in the history.
  Future<void> remember(String sql) async {
    try {
      final entries = await history();
      entries
        ..remove(sql)
        ..insert(0, sql);
      if (entries.length > _maxHistory) entries.removeLast();
      await _storage.saveHistory(connection.id, entries);
    } catch (e) {
      // Not worth stopping the query.
      debugPrint('Could not save the query history: $e');
    }
  }

  @override
  void dispose() {
    _disposed = true;
    if (!isLoading) _session?.close();
    super.dispose();
  }
}
