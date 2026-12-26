import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:myclientdb/model/db_connection.dart';
import 'package:myclientdb/model/mysql_service.dart';

String describeConnectionError(Object error) => error is TimeoutException
    ? 'Tiempo de espera agotado. Verifica el host, el puerto o el firewall.'
    : 'Error de conexión: $error';

/// Tests one connection and exposes the result.
class ConnectionViewModel extends ChangeNotifier {
  final MysqlService _mysqlService;
  ConnectionViewModel(this._mysqlService);

  bool isLoading = false;
  String? errorMessage;
  bool isSuccess = false;
  int? latencyMs;
  int _run = 0;

  Future<void> connect(DbConnection connection) async {
    reset();
    final run = _run;
    isLoading = true;
    notifyListeners();

    final stopwatch = Stopwatch()..start();
    String? error;

    try {
      await _mysqlService.testConnection(connection);
    } catch (e) {
      error = describeConnectionError(e);
    }

    // The form was edited or closed while the test was running.
    if (run != _run) return;
    isLoading = false;
    errorMessage = error;
    isSuccess = error == null;
    latencyMs = stopwatch.elapsedMilliseconds;
    notifyListeners();
  }

  /// Clears the result and ignores any test still running.
  void reset() {
    _run++;
    isLoading = false;
    errorMessage = null;
    isSuccess = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _run++;
    super.dispose();
  }
}
