import 'package:mysql_client/mysql_client.dart';
import 'package:myclientdb/model/db_connection.dart';

class MysqlService {
  Future<bool> testConnection(DbConnection connection) async{
    MySQLConnection ? db;
    try{
      db = await MySQLConnection.createConnection(
          host: connection.host,
          port: connection.port,
          userName: connection.user,
          password: connection.password
      );

      await db.connect();
      return true;
    }catch(e){
      print('Error TCP: $e');
      return false;
    }finally{
      await db?.close();
    }
  }
}