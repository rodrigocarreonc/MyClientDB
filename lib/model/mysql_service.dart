import 'package:mysql_client/mysql_client.dart';
import 'package:myclientdb/model/db_connection.dart';

class MysqlService {
  static const _timeout = Duration(seconds: 10);

  /// Throws on failure so the caller can show the real cause.
  Future<void> testConnection(DbConnection connection) async {
    MySQLConnection? db;
    try {
      // createConnection opens the TCP socket with no timeout of its own.
      db = await MySQLConnection.createConnection(
        host: connection.host,
        port: connection.port,
        userName: connection.user,
        password: connection.password,
        secure: connection.secure,
        databaseName: connection.database.isEmpty ? null : connection.database,
      ).timeout(_timeout);

      await db.connect(timeoutMs: _timeout.inMilliseconds);
    } finally {
      try {
        await db?.close();
      } catch (_) {
        // The library refuses to close a connection that never opened, and
        // that must not hide the real error.
      }
    }
  }
}
