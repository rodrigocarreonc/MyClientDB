import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:myclientdb/model/db_connection.dart';
import 'package:myclientdb/model/mysql_service.dart';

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
  }, skip: host == null ? 'MYSQL_TEST_HOST is not set' : false);
}
