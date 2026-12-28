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
      expect(
        await session.tables('app_test'),
        containsAllInOrder(['a_view', 'users']),
      );
      expect(await session.tables("it's \\ missing"), isEmpty);
    });

    test('runs queries with a row limit, NULLs and errors', () async {
      final session = await MysqlService().open(
        DbConnection(
          id: '1',
          host: host!,
          port: port,
          user: 'root',
          password: 'test',
        ),
      );
      addTearDown(session.close);
      expect(await session.currentDatabase(), isNull);
      await session.useDatabase('app_test');
      expect(await session.currentDatabase(), 'app_test');

      await session.execute('CREATE TABLE IF NOT EXISTS digits (n INT, t TEXT)');
      await session.execute('DELETE FROM digits');
      final inserted = await session.execute(
        "INSERT INTO digits VALUES (0,NULL),(1,'ñ; 😀'),(2,''),(3,''),(4,''),"
        "(5,''),(6,''),(7,''),(8,''),(9,'')",
      );
      expect(inserted.affectedRows, 10);

      final some = await session.execute(
        'SELECT n, t FROM digits ORDER BY n LIMIT 2;',
      );
      expect(some.columns, ['n', 't']);
      expect(some.rows, [
        ['0', null],
        ['1', 'ñ; 😀'],
      ]);

      const all = 'SELECT a.n FROM digits a, digits b, digits c, digits d';
      expect(
        (await session.execute(all)).rows,
        hasLength(MysqlSession.maxRows),
      );
      expect((await session.execute('$all LIMIT 1500')).rows, hasLength(1500));

      await expectLater(session.execute('SELECT nope'), failsWith('1054'));
      expect((await session.execute('SELECT 5')).rows, [
        ['5'],
      ]);
      await expectLater(
        session.execute("SELECT UNHEX('FF00')"),
        throwsFormatException,
      );
    });

    test('notices a closed connection without waiting for the timeout', () async {
      Future<MysqlSession> open() => MysqlService().open(
        DbConnection(
          id: '1',
          host: host!,
          port: port,
          user: 'root',
          password: 'test',
        ),
      );
      final session = await open();
      final other = await open();
      addTearDown(session.close);
      addTearDown(other.close);
      expect(await session.isAlive(), isTrue);

      final id = (await session.execute('SELECT CONNECTION_ID()')).rows[0][0];
      final running = expectLater(
        session.execute('SELECT SLEEP(30)'),
        throwsException,
      );
      await other.execute('KILL $id');
      await running.timeout(const Duration(seconds: 5));
      expect(await session.isAlive(), isFalse);
    });
  }, skip: host == null ? 'MYSQL_TEST_HOST is not set' : false);
}
