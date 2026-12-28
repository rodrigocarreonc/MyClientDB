import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:myclientdb/main.dart';
import 'package:myclientdb/model/connection_storage.dart';
import 'package:myclientdb/model/db_connection.dart';
import 'package:myclientdb/model/mysql_service.dart';
import 'package:myclientdb/model/query_result.dart';
import 'package:myclientdb/model/sql_text.dart';
import 'package:myclientdb/view/app_colors.dart';
import 'package:myclientdb/view/relative_time.dart';
import 'package:myclientdb/view/sql_console.dart';
import 'package:myclientdb/view/sql_editor.dart';
import 'package:mysql_client/exception.dart';
import 'package:myclientdb/viewmodel/connection_list_viewmodel.dart';
import 'package:myclientdb/viewmodel/connection_viewmodel.dart';
import 'package:myclientdb/viewmodel/explorer_viewmodel.dart';

/// Only the host "good" accepts connections.
class FakeMysqlService extends MysqlService {
  @override
  Future<void> testConnection(DbConnection connection) async {
    if (connection.host != 'good') throw Exception('refused');
  }

  final session = FakeSession();

  @override
  Future<MysqlSession> open(DbConnection connection) async {
    await testConnection(connection);
    session.alive = true;
    return session;
  }
}

class FakeSession implements MysqlSession {
  bool closed = false;
  bool broken = false;
  bool alive = true;
  String? current;
  final executed = <String>[];

  @override
  Future<bool> isAlive() async => alive;

  @override
  Future<void> useDatabase(String name) async => current = name;

  @override
  Future<String?> currentDatabase() async => current;

  @override
  Future<QueryResult> execute(String sql) async {
    executed.add(sql);
    if (sql == 'bad') throw const MySQLServerException('Syntax error', 1064);
    if (sql == 'lost') throw QueryTimeoutException();
    if (sql.startsWith('USE')) current = 'other';
    if (!sql.startsWith('SELECT')) {
      return const QueryResult(affectedRows: 3, elapsedMs: 5);
    }
    return const QueryResult(
      columns: ['id', 'name'],
      rows: [
        ['1204', 'Carlos'],
        ['1203', null],
      ],
      elapsedMs: 28,
    );
  }

  @override
  Future<List<String>> databases() async => ['app', 'other'];

  @override
  Future<List<String>> tables(String database) async {
    if (broken) throw Exception('gone away');
    return database == 'app'
        ? ['users', 'active_users', 'invoices']
        : const [];
  }

  @override
  Future<void> close() async => closed = true;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class PendingMysqlService extends MysqlService {
  var pending = Completer<void>();

  @override
  Future<void> testConnection(DbConnection connection) => pending.future;

  final session = FakeSession();

  @override
  Future<MysqlSession> open(DbConnection connection) async {
    await pending.future;
    return session;
  }
}

DbConnection _connection(
  String id,
  String host, [
  Environment environment = Environment.staging,
]) => DbConnection(
  id: id,
  name: 'DB $id',
  host: host,
  port: 3307,
  user: 'root',
  password: 'secret',
  database: 'app',
  secure: false,
  environment: environment,
);

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  Future<void> pumpApp(WidgetTester tester, [FakeMysqlService? service]) async {
    await tester.pumpWidget(MyApp(mysqlService: service ?? FakeMysqlService()));
    await tester.pumpAndSettle();
  }

  testWidgets('validates, then saves a new connection', (tester) async {
    await pumpApp(tester);
    expect(find.text('No hay conexiones guardadas'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('Puerto')), 'abc');
    await tester.ensureVisible(find.text('Guardar'));
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    expect(find.text('Puerto inválido'), findsOneWidget);
    expect(find.text('Campo obligatorio'), findsNWidgets(2));

    await tester.enterText(find.byKey(const ValueKey('Host / IP')), 'good');
    await tester.enterText(find.byKey(const ValueKey('Puerto')), '3306');
    await tester.enterText(find.byKey(const ValueKey('Usuario')), 'root');
    await tester.ensureVisible(find.text('Guardar'));
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    expect(find.text('root@good:3306'), findsOneWidget);
    expect(await ConnectionStorage().loadAll(), hasLength(1));
  });

  testWidgets('tests each saved connection separately', (tester) async {
    await ConnectionStorage().save(_connection('1', 'good'));
    await ConnectionStorage().save(_connection('2', 'bad'));
    await pumpApp(tester);

    await tester.tap(find.byTooltip('Opciones').first);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Probar conexión'));
    await tester.pumpAndSettle();
    expect(find.text('¡Conexión Exitosa!'), findsOneWidget);
    expect(find.textContaining('refused'), findsNothing);
    expect(find.text('ahora'), findsOneWidget);

    await tester.tap(find.byTooltip('Opciones').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Probar conexión'));
    await tester.pumpAndSettle();
    expect(find.text('¡Conexión Exitosa!'), findsOneWidget);
    expect(find.textContaining('refused'), findsOneWidget);

    final saved = {
      for (final c in await ConnectionStorage().loadAll()) c.id: c,
    };
    expect(saved['1']!.lastConnectedAt, isNotNull);
    expect(saved['2']!.lastConnectedAt, isNull);
  });

  testWidgets('search starts hidden, filters by alias or host, clears on hide', (
    tester,
  ) async {
    await ConnectionStorage().save(_connection('1', 'good'));
    await ConnectionStorage().save(_connection('2', 'bad'));
    await pumpApp(tester);
    expect(find.text('2 servidores guardados'), findsOneWidget);

    expect(find.byType(TextField), findsNothing);
    await tester.tap(find.byTooltip('Buscar'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'GOOD');
    await tester.pump();
    expect(find.text('DB 1'), findsOneWidget);
    expect(find.text('DB 2'), findsNothing);

    await tester.enterText(find.byType(TextField), 'db 2');
    await tester.pump();
    expect(find.text('DB 1'), findsNothing);
    expect(find.text('DB 2'), findsOneWidget);

    await tester.tap(find.byTooltip('Ocultar búsqueda'));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNothing);
    expect(find.text('DB 1'), findsOneWidget);
    expect(find.text('DB 2'), findsOneWidget);
  });

  test('sorts by environment, then by label', () async {
    DbConnection named(String name, Environment environment) => DbConnection(
      id: name,
      name: name,
      host: 'h',
      port: 1,
      user: 'u',
      password: '',
      environment: environment,
    );
    final viewModel = ConnectionListViewModel(
      ConnectionStorage(),
      FakeMysqlService(),
    );
    await viewModel.save(named('a', Environment.development));
    await viewModel.save(named('c', Environment.production));
    await viewModel.save(named('B', Environment.production));
    expect(viewModel.connections.map((c) => c.name), ['B', 'c', 'a']);
  });

  test('relativeTime', () {
    final now = DateTime(2026, 1, 10, 12);
    String ago(Duration d) => relativeTime(now.subtract(d), now: now);
    expect(ago(const Duration(seconds: 59)), 'ahora');
    expect(ago(const Duration(minutes: 2)), 'hace 2 min');
    expect(ago(const Duration(minutes: 60)), 'hace 1 h');
    expect(ago(const Duration(hours: 24)), 'ayer');
    expect(ago(const Duration(hours: 48)), 'hace 2 días');
  });

  testWidgets('form: test result, stale results, database and environment', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.byTooltip('Nueva conexión'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('Host / IP')), 'good');
    await tester.enterText(find.byKey(const ValueKey('Usuario')), 'root');
    await tester.tap(find.text('Probar conexión'));
    await tester.pumpAndSettle();
    expect(find.textContaining(RegExp(r'Conectado \(\d+ ms\)')), findsOneWidget);

    await tester.enterText(find.byKey(const ValueKey('Host / IP')), 'bad');
    await tester.pumpAndSettle();
    expect(find.textContaining('Conectado'), findsNothing);
    await tester.tap(find.text('Probar conexión'));
    await tester.pumpAndSettle();
    expect(find.textContaining('refused'), findsOneWidget);

    final database = find.byKey(const ValueKey('Base de datos por defecto'));
    await tester.ensureVisible(database);
    await tester.enterText(database, 'shop');
    await tester.ensureVisible(find.byTooltip('Pruebas'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Pruebas'));
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    final saved = (await ConnectionStorage().loadAll()).single;
    expect(saved.database, 'shop');
    expect(saved.environment, Environment.testing);
  });

  test('a test still running is ignored after reset or dispose', () async {
    final service = PendingMysqlService();
    final viewModel = ConnectionViewModel(service);
    final first = viewModel.connect(_connection('1', 'good'));
    viewModel.reset();
    service.pending.complete();
    await first;
    expect(viewModel.isSuccess, isFalse);
    expect(viewModel.isLoading, isFalse);

    service.pending = Completer();
    final second = viewModel.connect(_connection('1', 'good'));
    viewModel.dispose();
    service.pending.complete();
    await second;
  });

  testWidgets('explorer lists, filters and switches database, then closes', (
    tester,
  ) async {
    await ConnectionStorage().save(_connection('1', 'good'));
    final service = FakeMysqlService();
    await pumpApp(tester, service);
    await tester.tap(find.text('DB 1'));
    await tester.pumpAndSettle();
    expect(find.text('TABLAS (3)'), findsOneWidget);
    expect((await ConnectionStorage().loadAll()).single.lastConnectedAt, isNotNull);

    await tester.enterText(find.byType(TextField), 'USERS');
    await tester.pump();
    expect(find.text('TABLAS (2)'), findsOneWidget);
    expect(find.text('invoices'), findsNothing);
    await tester.enterText(find.byType(TextField), '');

    await tester.tap(find.byType(DropdownButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('other').last);
    await tester.pumpAndSettle();
    expect(find.text('No hay tablas'), findsOneWidget);

    await tester.tap(find.byTooltip('Volver'));
    await tester.pumpAndSettle();
    expect(service.session.closed, isTrue);
    expect(find.text('ahora'), findsOneWidget);
  });

  testWidgets('explorer lists the databases when none is selected', (
    tester,
  ) async {
    await ConnectionStorage().save(
      DbConnection(
        id: '1',
        name: 'DB 1',
        host: 'good',
        port: 3306,
        user: 'root',
        password: '',
      ),
    );
    final service = FakeMysqlService();
    await pumpApp(tester, service);
    await tester.tap(find.text('DB 1'));
    await tester.pumpAndSettle();
    expect(find.text('BASES DE DATOS (2)'), findsOneWidget);
    expect(find.byType(DropdownButton<String>), findsNothing);

    await tester.enterText(find.byType(TextField), 'AP');
    await tester.pump();
    expect(find.text('BASES DE DATOS (1)'), findsOneWidget);
    expect(find.widgetWithText(Card, 'other'), findsNothing);

    await tester.tap(find.widgetWithText(Card, 'app'));
    await tester.pumpAndSettle();
    expect(service.session.current, 'app');
    expect(find.byType(DropdownButton<String>), findsOneWidget);
    // The filter typed for the databases does not apply to the tables.
    expect(find.text('TABLAS (3)'), findsOneWidget);
    expect(find.text('Filtrar tablas...'), findsOneWidget);
    expect(
      tester.widget<EditableText>(find.byType(EditableText)).controller.text,
      isEmpty,
    );
  });

  testWidgets('tapping a table runs its SELECT in the console', (
    tester,
  ) async {
    await ConnectionStorage().save(
      _connection('1', 'good', Environment.production),
    );
    final service = FakeMysqlService();
    await pumpApp(tester, service);
    await tester.tap(find.text('DB 1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Consola SQL'));
    await tester.pumpAndSettle();
    final editor = find.descendant(
      of: find.byType(SqlEditor),
      matching: find.byType(TextField),
    );
    await tester.enterText(editor, 'UPDATE draft');
    await tester.tap(find.text('Explorar'));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(Card, 'users'));
    await tester.pumpAndSettle();
    expect(service.session.executed, ['SELECT * FROM users;']);
    expect(
      tester.widget<TextField>(editor).controller!.text,
      'SELECT * FROM users;',
    );
    expect(find.text('2 filas en 28 ms'), findsOneWidget);
    // The replaced draft is not lost.
    expect(await ConnectionStorage().loadHistory('1'), [
      'SELECT * FROM users;',
      'UPDATE draft',
    ]);
  });

  testWidgets('explorer shows the error and reconnects', (tester) async {
    await ConnectionStorage().save(_connection('1', 'good'));
    final service = FakeMysqlService()..session.broken = true;
    await pumpApp(tester, service);
    await tester.tap(find.text('DB 1'));
    await tester.pumpAndSettle();
    expect(find.textContaining('gone away'), findsOneWidget);
    expect(find.text('Sin conexión'), findsOneWidget);

    service.session.broken = false;
    await tester.tap(find.text('Reintentar'));
    await tester.pumpAndSettle();
    expect(find.text('TABLAS (3)'), findsOneWidget);
  });

  test('explorer closed while connecting still closes the session', () async {
    final service = PendingMysqlService();
    final viewModel = ExplorerViewModel(_connection('1', 'good'), service, ConnectionStorage(), () {});
    final connecting = viewModel.connect();
    viewModel.dispose();
    service.pending.complete();
    await connecting;
    expect(service.session.closed, isTrue);
  });

  testWidgets('console runs queries, shows errors and keeps history', (
    tester,
  ) async {
    await ConnectionStorage().save(_connection('1', 'good'));
    final service = FakeMysqlService();
    await pumpApp(tester, service);
    await tester.tap(find.text('DB 1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Consola SQL'));
    await tester.pumpAndSettle();

    final editor = find.descendant(
      of: find.byType(SqlEditor),
      matching: find.byType(TextField),
    );
    Future<void> run(String sql) async {
      await tester.enterText(editor, sql);
      await tester.tap(find.text('Ejecutar'));
      await tester.pumpAndSettle();
    }

    await run('SELECT 1');
    expect(find.text('2 filas en 28 ms'), findsOneWidget);
    expect(find.text('Carlos'), findsOneWidget);
    expect(find.text('NULL'), findsOneWidget);

    await run('UPDATE x');
    expect(find.text('3 filas afectadas en 5 ms'), findsOneWidget);
    await run('bad');
    expect(find.text('Syntax error (1064)'), findsOneWidget);

    await run('SELECT 1; DELETE FROM x');
    expect(find.text('Ejecuta una sola sentencia a la vez.'), findsOneWidget);
    expect(service.session.executed, ['SELECT 1', 'UPDATE x', 'bad']);

    await run('USE other');
    expect(
      find.descendant(of: find.byType(AppBar), matching: find.text('other')),
      findsOneWidget,
    );

    await tester.tap(find.byTooltip('Historial'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile, 'UPDATE x'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(editor).controller!.text, 'UPDATE x');
    expect(await ConnectionStorage().loadHistory('1'), [
      'USE other',
      'bad',
      'UPDATE x',
      'SELECT 1',
    ]);

    // Back goes to the tables first, and only then leaves.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Filtrar tablas...'), findsOneWidget);
    expect(service.session.closed, isFalse);
  });

  testWidgets('console confirms changes in production only', (tester) async {
    await ConnectionStorage().save(
      _connection('1', 'good', Environment.production),
    );
    final service = FakeMysqlService();
    await pumpApp(tester, service);
    await tester.tap(find.text('DB 1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Consola SQL'));
    await tester.pumpAndSettle();
    Future<void> run(String sql) async {
      await tester.enterText(
        find.descendant(
          of: find.byType(SqlEditor),
          matching: find.byType(TextField),
        ),
        sql,
      );
      await tester.tap(find.text('Ejecutar'));
      await tester.pumpAndSettle();
    }

    await run('SELECT 1');
    expect(find.byType(AlertDialog), findsNothing);

    await run('DELETE FROM x');
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(service.session.executed, ['SELECT 1']);

    await run('DELETE FROM x');
    await tester.tap(find.text('Sí, ejecutar'));
    await tester.pumpAndSettle();
    expect(service.session.executed, ['SELECT 1', 'DELETE FROM x']);
  });

  test('isReadOnly', () {
    for (final sql in [
      'select 1',
      '-- delete\nSELECT * FROM a',
      '(SELECT 1) UNION (SELECT 2)',
      "WITH a AS (SELECT 'delete') SELECT * FROM a",
      'SHOW TABLES',
      'use app',
    ]) {
      expect(isReadOnly(sql), isTrue, reason: sql);
    }
    for (final sql in [
      'DELETE FROM a',
      '/* select */ UPDATE a SET b = 1',
      'WITH a AS (SELECT 1) DELETE FROM b',
      'DROP TABLE a',
      'CALL selected()',
      'SET GLOBAL a = 1',
      'selection',
    ]) {
      expect(isReadOnly(sql), isFalse, reason: sql);
    }
  });

  test('console reconnects after losing the connection', () async {
    final service = FakeMysqlService();
    final viewModel = ExplorerViewModel(
      _connection('1', 'good'),
      service,
      ConnectionStorage(),
      () {},
    );
    await viewModel.connect();
    await viewModel.runQuery('lost');
    expect(viewModel.queryError, contains('Puede seguir ejecutándose'));
    expect(viewModel.latencyMs, isNull);

    service.session.closed = false;
    await viewModel.runQuery('SELECT 1');
    expect(service.session.closed, isTrue);
    expect(viewModel.queryResult!.rows, hasLength(2));
    expect(viewModel.errorMessage, isNull);
    expect(viewModel.database, 'app');
  });

  test('reopens a session lost in the background', () async {
    final service = FakeMysqlService();
    final session = service.session;
    final viewModel = ExplorerViewModel(
      _connection('1', 'good'),
      service,
      ConnectionStorage(),
      () {},
    );
    await viewModel.connect();

    session
      ..alive = false
      ..current = null;
    await viewModel.runQuery('SELECT 1');
    expect(viewModel.queryError, isNull);
    expect(viewModel.queryResult!.rows, hasLength(2));
    expect(session.closed, isTrue);
    expect(session.current, 'app');

    session.alive = false;
    await viewModel.selectDatabase('other');
    expect(viewModel.errorMessage, isNull);
    expect(session.current, 'other');

    // The first half of the transaction is gone: the rest must not run.
    await viewModel.runQuery('START TRANSACTION');
    session.alive = false;
    await viewModel.runQuery('DELETE FROM users');
    expect(viewModel.queryError, contains('la sesión se cerró'));
    expect(session.executed, isNot(contains('DELETE FROM users')));

    await viewModel.runQuery('SELECT 2');
    expect(viewModel.queryError, isNull);
    expect(viewModel.errorMessage, isNull);
  });

  test('detects several statements, ignoring strings and comments', () {
    expect(hasMultipleStatements('SELECT 1;'), isFalse);
    expect(hasMultipleStatements('SELECT 1; -- done; bye\n'), isFalse);
    expect(hasMultipleStatements("SELECT 'a;b', \"c;d\", `e;f`;"), isFalse);
    expect(hasMultipleStatements(r"SELECT 'it\'s; ok', 'it''s; ok'"), isFalse);
    expect(hasMultipleStatements('/* a; b */ SELECT 1 # c; d'), isFalse);
    expect(hasMultipleStatements('SELECT 1; SELECT 2'), isTrue);
    expect(hasMultipleStatements("SELECT 'a'; DROP TABLE b"), isTrue);
    expect(hasMultipleStatements('SELECT 5--3; SELECT 2'), isTrue);
    expect(changesSchema('-- note\nuse app'), isTrue);
    expect(changesSchema('SELECT * FROM users'), isFalse);
    expect(changesSession('create temporary table a (b INT)'), isTrue);
    expect(changesSession('CREATE TABLE a (b INT)'), isFalse);
    expect(bareSql(' -- nothing'), isEmpty);
  });

  test('suggests and completes tables', () {
    final controller = SqlController();
    const tables = ['active_users', 'order', 'my-table', 'users'];
    List<String> typing(String sql) {
      controller.value = TextEditingValue(
        text: sql,
        selection: TextSelection.collapsed(offset: sql.length),
      );
      return controller.suggestTables(tables);
    }

    String completing(String sql, String table) {
      typing(sql);
      controller.completeTable(table);
      return controller.text;
    }

    expect(typing('SELECT us'), isEmpty);
    expect(typing('SELECT * FROM'), isEmpty);
    expect(typing('SELECT * FROM '), tables);
    expect(typing('SELECT *\nfrom US'), ['users', 'active_users']);
    expect(typing('SELECT * FROM users'), ['active_users']);
    expect(typing('SELECT * FROM users '), isEmpty);
    expect(typing('SELECT * FROM a JOIN or'), ['order']);

    expect(sqlName('users'), 'users');
    expect(sqlName('we`ird'), '`we``ird`');
    expect(completing('SELECT * FROM us', 'users'), 'SELECT * FROM users ');
    expect(completing('UPDATE `us', 'users'), 'UPDATE users ');
    expect(completing('INSERT INTO or', 'order'), 'INSERT INTO `order` ');
    expect(completing('DROP TABLE ', 'my-table'), 'DROP TABLE `my-table` ');

    // With text after the cursor.
    controller.value = const TextEditingValue(
      text: 'SELECT * FROM us WHERE id = 1',
      selection: TextSelection.collapsed(offset: 16),
    );
    controller.completeTable('users');
    expect(controller.text, 'SELECT * FROM users WHERE id = 1');
    expect(controller.selection.baseOffset, 19);
  });

  testWidgets('console suggests tables of the selected database', (
    tester,
  ) async {
    await ConnectionStorage().save(_connection('1', 'good'));
    await pumpApp(tester);
    await tester.tap(find.text('DB 1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Consola SQL'));
    await tester.pumpAndSettle();
    final editor = find.descendant(
      of: find.byType(SqlEditor),
      matching: find.byType(TextField),
    );
    await tester.enterText(editor, 'SELECT * FROM inv');
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(OutlinedButton, 'invoices'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(editor).controller!.text,
      'SELECT * FROM invoices ',
    );
    expect(find.widgetWithText(OutlinedButton, 'invoices'), findsNothing);
  });

  testWidgets('snippet bar always shows a cut item', (tester) async {
    addTearDown(tester.view.reset);
    tester.view.devicePixelRatio = 1;
    final viewModel = ExplorerViewModel(
      _connection('1', 'good'),
      FakeMysqlService(),
      ConnectionStorage(),
      () {},
    )..tables = ['users', 'user_roles', 'active_users', 'invoices'];
    final controller = SqlController();
    addTearDown(controller.dispose);
    for (final width in [320.0, 360.0, 375.0, 393.0, 412.0, 430.0, 480.0]) {
      tester.view.physicalSize = Size(width, 800);
      await tester.pumpWidget(
        MaterialApp(
          home: SqlConsole(
            viewModel: viewModel,
            controller: controller,
            keyboardOpen: true,
          ),
        ),
      );
      for (final sql in ['', 'SELECT * FROM us']) {
        await tester.enterText(find.byType(TextField), sql);
        await tester.pumpAndSettle();
        final buttons = find.byType(OutlinedButton);
        final cut = [
          for (var i = 0; i < buttons.evaluate().length; i++)
            tester.getRect(buttons.at(i)),
        ].where((r) => r.left < width && r.right > width);
        final reason = '$width "$sql"';
        expect(cut, hasLength(1), reason: reason);
        final visible = (width - cut.single.left) / cut.single.width;
        expect(visible, inInclusiveRange(0.25, 0.75), reason: reason);
      }
    }
  });

  test('snippets are typed at the cursor', () {
    final controller = SqlController()
      ..insert('SELECT')
      ..insert('*')
      ..insert('FROM');
    expect(controller.text, 'SELECT * FROM ');
    controller.selection = const TextSelection(baseOffset: 7, extentOffset: 8);
    controller.insert("'");
    expect(controller.text, "SELECT ' FROM ");
    expect(controller.selection.baseOffset, 8);
  });

  testWidgets('edits in place and deletes', (tester) async {
    await ConnectionStorage().save(_connection('1', 'good'));
    await pumpApp(tester);

    await tester.tap(find.byTooltip('Opciones'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Editar'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('Host / IP')), 'other');
    await tester.ensureVisible(find.text('Guardar'));
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    final saved = (await ConnectionStorage().loadAll()).single;
    expect(saved.toJson(), _connection('1', 'other').toJson());

    await tester.tap(find.byTooltip('Eliminar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Eliminar'));
    await tester.pumpAndSettle();
    expect(find.text('No hay conexiones guardadas'), findsOneWidget);
    expect(await ConnectionStorage().loadAll(), isEmpty);
  });

  testWidgets('follows the system theme, even while open', (tester) async {
    final platform = tester.platformDispatcher;
    addTearDown(platform.clearPlatformBrightnessTestValue);
    platform.platformBrightnessTestValue = Brightness.dark;
    await ConnectionStorage().save(_connection('1', 'good'));
    await pumpApp(tester);

    Color? colorOf(String text) => tester.widget<Text>(find.text(text)).style?.color;
    expect(colorOf('Conexiones'), AppColors.dark.text);
    expect(tester.widget<Card>(find.byType(Card)).color, AppColors.dark.surface);

    await tester.tap(find.text('DB 1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('users'));
    await tester.pumpAndSettle();
    Color? editorColor() => tester
        .widget<TextField>(
          find.descendant(of: find.byType(SqlEditor), matching: find.byType(TextField)),
        )
        .style
        ?.color;
    expect(colorOf('Carlos'), AppColors.dark.text);
    expect(editorColor(), AppColors.dark.text);

    platform.platformBrightnessTestValue = Brightness.light;
    await tester.pumpAndSettle();
    expect(colorOf('Carlos'), AppColors.light.text);
    expect(editorColor(), AppColors.light.text);
  });
}
