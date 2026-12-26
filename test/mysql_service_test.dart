import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:myclientdb/model/db_connection.dart';
import 'package:myclientdb/model/mysql_service.dart';
import 'package:mysql_client/mysql_client.dart';

/// Needs a real server: root password "test" and a database "app_test".
void main() {
  final host = Platform.environment['MYSQL_TEST_HOST'];
  final port = int.parse(Platform.environment['MYSQL_TEST_PORT'] ?? '3306');

  Matcher failsWith(String text) =>
      throwsA(predicate((e) => '$e'.contains(text), 'error with "$text"'));

  Future<void> connect({String password = 'test', String database = ''}) =>
      MysqlService().testConnection(
        DbConnection(
          id: '1',
          host: host!,
          port: port,
          user: 'root',
          password: password,
          database: database,
        ),
      );

  group('MysqlService', () {
    test('connects with SSL', () => connect());

    test('connects to the default database', () => connect(database: 'app_test'));

    test('rejects a wrong password', () {
      return expectLater(
        connect(password: 'wrong'),
        failsWith('Access denied'),
      );
    });

    test('rejects a missing database', () {
      return expectLater(
        connect(database: 'missing'),
        failsWith('Unknown database'),
      );
    });

    test('lists databases, tables and views', () async {
      final db = await MySQLConnection.createConnection(
        host: host!,
        port: port,
        userName: 'root',
        password: 'test',
        databaseName: 'app_test',
      );
      await db.connect();
      await db.execute('CREATE OR REPLACE VIEW a_view AS SELECT 1');
      await db.execute('CREATE TABLE IF NOT EXISTS users (id INT PRIMARY KEY)');
      await db.execute('REPLACE INTO users VALUES (1), (2), (3)');
      await db.execute('ANALYZE TABLE users');
      await db.close();

      final session = await MysqlService().open(
        DbConnection(
          id: '1',
          host: host,
          port: port,
          user: 'root',
          password: 'test',
        ),
      );
      addTearDown(session.close);
      expect(await session.databases(), contains('app_test'));
      final tables = await session.tables('app_test');
      expect(tables.map((t) => (t.name, t.approxRows)), [
        ('a_view', null),
        ('users', 3),
      ]);
      expect(await session.tables("it's \\ missing"), isEmpty);
    });
  }, skip: host == null ? 'MYSQL_TEST_HOST is not set' : false);
}
