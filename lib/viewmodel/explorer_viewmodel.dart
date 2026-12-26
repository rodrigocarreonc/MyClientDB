import 'package:flutter/foundation.dart';
import 'package:myclientdb/model/db_connection.dart';
import 'package:myclientdb/model/db_table.dart';
import 'package:myclientdb/model/mysql_service.dart';
import 'package:myclientdb/viewmodel/connection_viewmodel.dart';

/// Keeps a connection open and browses its databases and tables.
class ExplorerViewModel extends ChangeNotifier {
  final DbConnection connection;
  final MysqlService _mysqlService;
  final VoidCallback _onConnected;
  ExplorerViewModel(this.connection, this._mysqlService, this._onConnected);

  bool isLoading = false;
  String? errorMessage;

  /// Time taken to connect; null while disconnected.
  int? latencyMs;
  List<String> databases = [];
  late String? database = connection.database.isEmpty ? null : connection.database;
  List<DbTable> tables = [];
  MysqlSession? _session;
  bool _disposed = false;

  /// Also reconnects after an error, keeping the selected database.
  Future<void> connect() => _run(() async {
    await _session?.close();
    _session = null;
    final stopwatch = Stopwatch()..start();
    final session = _session = await _mysqlService.open(connection);
    latencyMs = stopwatch.elapsedMilliseconds;
    _onConnected();
    databases = await session.databases();
    if (!databases.contains(database)) database = null;
    await _loadTables();
  });

  Future<void> selectDatabase(String name) => _run(() {
    database = name;
    return _loadTables();
  });

  Future<void> _loadTables() async {
    tables = [];
    if (database != null) tables = await _session!.tables(database!);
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
    isLoading = false;
    // The screen was closed meanwhile: dispose left the session to us.
    if (_disposed) {
      await _session?.close();
      return;
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    if (!isLoading) _session?.close();
    super.dispose();
  }
}
