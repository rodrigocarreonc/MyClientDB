import 'dart:async';
import 'dart:io';

import 'package:myclientdb/model/db_connection.dart';
import 'package:myclientdb/model/query_result.dart';
import 'package:mysql_client/mysql_client.dart';

const _timeout = Duration(seconds: 10);

class MysqlService {
  /// Throws on failure so the caller can show the real cause.
  Future<void> testConnection(DbConnection connection) async {
    final session = await open(connection);
    await session.close();
  }

  /// Throws on failure. The caller must close the session.
  Future<MysqlSession> open(DbConnection connection) async {
    // createConnection opens the TCP socket with no timeout of its own.
    final db = await MySQLConnection.createConnection(
      host: connection.host,
      port: connection.port,
      userName: connection.user,
      password: connection.password,
      secure: connection.secure,
      databaseName: connection.database.isEmpty ? null : connection.database,
    ).timeout(_timeout);

    final session = MysqlSession._(db);
    try {
      await db.connect(timeoutMs: _timeout.inMilliseconds);
    } catch (_) {
      await session.close();
      rethrow;
    }
    return session;
  }
}

class QueryTimeoutException implements Exception {}

/// The connection closed and took with it what only existed in its session.
class SessionLostException implements Exception {
  @override
  String toString() =>
      'la sesión se cerró y se perdieron sus transacciones sin confirmar, '
      'variables y tablas temporales. El siguiente intento abrirá una nueva.';
}

/// An open connection to a server.
class MysqlSession {
  /// Most rows a query returns unless it has its own LIMIT, to protect the
  /// phone's memory.
  static const maxRows = 1000;
  static const _queryTimeout = Duration(seconds: 60);

  bool _limited = false;
  final MySQLConnection _db;
  Future<void> _running = Future.value();
  final _closed = Completer<void>();
  MysqlSession._(this._db) {
    // After the current microtasks, so a query that made the library close the
    // connection fails with its own error.
    _db.onClose(() => Timer.run(_closed.complete));
  }

  /// Asks the server: a connection cut in the background can still look open.
  Future<bool> isAlive() async {
    try {
      await _query('SELECT 1');
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<List<String>> databases() async {
    // These lists have a LIMIT because sql_select_limit would cut them.
    final result = await _query(
      'SELECT SCHEMA_NAME FROM information_schema.SCHEMATA '
      'ORDER BY SCHEMA_NAME LIMIT 100000',
    );
    return [for (final row in result.rows) row.colAt(0)!];
  }

  Future<List<String>> tables(String database) async {
    final result = await _query(
      'SELECT TABLE_NAME FROM information_schema.TABLES '
      'WHERE TABLE_SCHEMA = :database ORDER BY TABLE_NAME LIMIT 100000',
      {'database': database},
    );
    return [for (final row in result.rows) row.colAt(0)!];
  }

  Future<void> useDatabase(String name) =>
      _query('USE `${name.replaceAll('`', '``')}`');

  Future<String?> currentDatabase() async =>
      (await _query('SELECT DATABASE()')).rows.first.colAt(0);

  /// Runs a single statement written by the user.
  Future<QueryResult> execute(String sql) async {
    if (!_limited) {
      await _query('SET SESSION sql_select_limit = $maxRows');
      _limited = true;
    }
    final stopwatch = Stopwatch()..start();
    final IResultSet result;
    try {
      result = await _query(sql, null, _queryTimeout);
    } on TimeoutException {
      throw QueryTimeoutException();
    }
    return QueryResult(
      columns: [for (final column in result.cols) column.name],
      rows: [
        for (final row in result.rows)
          [for (var i = 0; i < row.numOfColumns; i++) row.colAt(i)],
      ],
      affectedRows: result.affectedRows.toInt(),
      elapsedMs: stopwatch.elapsedMilliseconds,
    );
  }

  Future<IResultSet> _query(
    String sql, [
    Map<String, dynamic>? params,
    Duration timeout = _timeout,
  ]) {
    final result = Future.any([
      _db.execute(sql, params),
      // The library never answers a query whose connection closes.
      _closed.future.then((_) => throw const SocketException.closed()),
    ]).timeout(timeout);
    _running = result.then((_) {}, onError: (_) {});
    return result;
  }

  /// Never throws: a failed close must not hide the error that led to it.
  Future<void> close() async {
    // The library refuses to close in the middle of a query.
    await _running;
    try {
      await _db.close();
    } catch (_) {}
  }
}
