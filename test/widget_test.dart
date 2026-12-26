import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:myclientdb/main.dart';
import 'package:myclientdb/model/connection_storage.dart';
import 'package:myclientdb/model/db_connection.dart';
import 'package:myclientdb/model/mysql_service.dart';

/// Only the host "good" accepts connections.
class FakeMysqlService extends MysqlService {
  @override
  Future<void> testConnection(DbConnection connection) async {
    if (connection.host != 'good') throw Exception('refused');
  }
}

DbConnection _connection(String id, String host) => DbConnection(
  id: id,
  name: 'DB $id',
  host: host,
  port: 3307,
  user: 'root',
  password: 'secret',
  secure: false,
);

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  Future<void> pumpApp(WidgetTester tester) async {
    await tester.pumpWidget(MyApp(mysqlService: FakeMysqlService()));
    await tester.pumpAndSettle();
  }

  testWidgets('validates, then saves a new connection', (tester) async {
    await pumpApp(tester);
    expect(find.text('No hay conexiones guardadas'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, 'Puerto'), 'abc');
    await tester.ensureVisible(find.text('Guardar'));
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    expect(find.text('Puerto inválido'), findsOneWidget);
    expect(find.text('Campo obligatorio'), findsNWidgets(2));

    await tester.enterText(find.widgetWithText(TextFormField, 'Host'), 'good');
    await tester.enterText(find.widgetWithText(TextFormField, 'Puerto'), '3306');
    await tester.enterText(find.widgetWithText(TextFormField, 'Usuario'), 'root');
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

    await tester.tap(find.byTooltip('Opciones').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Probar conexión'));
    await tester.pumpAndSettle();
    expect(find.text('¡Conexión Exitosa!'), findsOneWidget);
    expect(find.textContaining('refused'), findsOneWidget);
  });

  testWidgets('edits in place and deletes', (tester) async {
    await ConnectionStorage().save(_connection('1', 'good'));
    await pumpApp(tester);

    await tester.tap(find.byTooltip('Opciones'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Editar'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, 'Host'), 'other');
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
}
