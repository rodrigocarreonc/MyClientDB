import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:myclientdb/model/db_connection.dart';
import 'package:myclientdb/model/mysql_service.dart';

/// Tests one connection and exposes the result.
class ConnectionViewModel extends ChangeNotifier {
  final MysqlService _mysqlService;
  ConnectionViewModel(this._mysqlService);

  bool isLoading = false;
  String? errorMessage;
  bool isSuccess = false;
  bool _disposed = false;

  Future<void> connect(DbConnection connection) async {
    isLoading = true;
    errorMessage = null;
    isSuccess = false;
    notifyListeners();

    try {
      await _mysqlService.testConnection(connection);
      isSuccess = true;
    } on TimeoutException {
      errorMessage = "Tiempo de espera agotado. Verifica el host, el puerto o el firewall.";
    } catch (e) {
      errorMessage = "Error de conexión: $e";
    }

    isLoading = false;
    // The form can be closed while its test is still running.
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
