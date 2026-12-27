import 'package:flutter/foundation.dart';
import 'package:myclientdb/model/connection_storage.dart';
import 'package:myclientdb/model/db_connection.dart';
import 'package:myclientdb/model/mysql_service.dart';
import 'package:myclientdb/viewmodel/connection_viewmodel.dart';
import 'package:myclientdb/viewmodel/explorer_viewmodel.dart';

class ConnectionListViewModel extends ChangeNotifier {
  final ConnectionStorage _storage;
  final MysqlService _mysqlService;
  ConnectionListViewModel(this._storage, this._mysqlService);

  bool isLoading = true;
  String? errorMessage;
  List<DbConnection> connections = [];
  final _testers = <String, ConnectionViewModel>{};

  ConnectionViewModel newTester() => ConnectionViewModel(_mysqlService);

  ExplorerViewModel newExplorer(DbConnection connection) => ExplorerViewModel(
    connection,
    _mysqlService,
    _storage,
    () => _markConnected(connection),
  );

  /// Kept here, not in the list tile, so results survive scrolling.
  ConnectionViewModel testerFor(String id) =>
      _testers.putIfAbsent(id, newTester);

  Future<void> load() async {
    try {
      connections = await _storage.loadAll();
      _sort();
    } catch (e) {
      errorMessage = 'No se pudieron leer las conexiones guardadas: $e';
    }
    isLoading = false;
    notifyListeners();
  }

  Future<void> test(DbConnection connection) async {
    final tester = testerFor(connection.id);
    await tester.connect(connection);
    if (tester.isSuccess) await _markConnected(connection);
  }

  Future<void> _markConnected(DbConnection connection) async {
    // Edited or deleted meanwhile: saving would bring the old one back.
    if (!connections.contains(connection)) return;
    connection.lastConnectedAt = DateTime.now();
    notifyListeners();
    try {
      await _storage.save(connection);
    } catch (e) {
      // Only the date is lost; the connection itself succeeded.
      debugPrint('Could not save the last connection date: $e');
    }
  }

  /// Adds the connection, or replaces the one with the same id.
  Future<void> save(DbConnection connection) async {
    await _storage.save(connection);
    _remove(connection.id);
    connections.add(connection);
    _sort();
    notifyListeners();
  }

  Future<void> delete(String id) async {
    await _storage.delete(id);
    _remove(id);
    notifyListeners();
  }

  void _remove(String id) {
    connections.removeWhere((c) => c.id == id);
    // The old test result no longer applies.
    _testers.remove(id);
  }

  /// By environment, production first, then by label.
  void _sort() => connections.sort((a, b) {
    final byEnvironment = a.environment.index.compareTo(b.environment.index);
    return byEnvironment != 0
        ? byEnvironment
        : a.label.toLowerCase().compareTo(b.label.toLowerCase());
  });
}
