import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:myclientdb/model/db_connection.dart';
import 'package:myclientdb/model/mysql_service.dart';

class ConnectionViewModel extends ChangeNotifier{
  final MysqlService _mysqlService;
  ConnectionViewModel(this._mysqlService);

  bool isLoading = false;
  String? errorMessage;
  bool isSuccess = false;

  Future<void> connect(String host, int port, String user, String password, {bool secure = true}) async{
    isLoading = true;
    errorMessage = null;
    isSuccess = false;
    notifyListeners();

    final connection = DbConnection(host: host, port: port, user: user, password: password, secure: secure);

    try {
      await _mysqlService.testConnection(connection);
      isSuccess = true;
    } on TimeoutException {
      errorMessage = "Tiempo de espera agotado. Verifica el host, el puerto o el firewall.";
    } catch (e) {
      errorMessage = "Error de conexión: $e";
    }

    isLoading = false;
    notifyListeners();
  }
}
