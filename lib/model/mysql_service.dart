import 'package:myclientdb/model/db_connection.dart';
import 'package:myclientdb/model/db_table.dart';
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

/// An open connection to a server.
class MysqlSession {
  final MySQLConnection _db;
  Future<void> _running = Future.value();
  MysqlSession._(this._db);

  Future<List<String>> databases() async {
    final result = await _query('SHOW DATABASES');
    return [for (final row in result.rows) row.colAt(0)!];
  }

  Future<List<DbTable>> tables(String database) async {
    final result = await _query(
      'SELECT TABLE_NAME, TABLE_ROWS FROM information_schema.TABLES '
      'WHERE TABLE_SCHEMA = :database ORDER BY TABLE_NAME',
      {'database': database},
    );
    return [
      for (final row in result.rows)
        DbTable(row.colAt(0)!, int.tryParse(row.colAt(1) ?? '')),
    ];
  }

  Future<IResultSet> _query(String sql, [Map<String, dynamic>? params]) {
    final result = _db.execute(sql, params).timeout(_timeout);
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
