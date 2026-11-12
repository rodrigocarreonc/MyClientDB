import 'package:flutter/cupertino.dart';
import 'package:myclientdb/model/db_connection.dart';
import 'package:myclientdb/model/mysql_service.dart';

class ConnectionViewModel extends ChangeNotifier{
  final MysqlService _mysqlService;
  ConnectionViewModel(this._mysqlService);

  bool isLoading = false;
  String? errorMessage;
  bool isSuccess = false;

  Future<void> connect(String host, int port, String user, String password) async{
    isLoading = true;
    errorMessage = null;
    isSuccess = false;
    notifyListeners();

    final connection = DbConnection(host: host, port: port, user: user, password: password);

    final success = await _mysqlService.testConnection(connection);

    isLoading = false;
    if(success){
      isSuccess = true;
    }else{
      errorMessage = "Error de conexión. Verifica las credenciales o el firewall.";
    }
    notifyListeners();
  }
}