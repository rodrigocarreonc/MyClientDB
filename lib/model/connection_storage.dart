import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:myclientdb/model/db_connection.dart';

/// Keeps each connection, password included, as one encrypted entry.
class ConnectionStorage {
  static const _prefix = 'connection_';
  static const _storage = FlutterSecureStorage();

  Future<List<DbConnection>> loadAll() async {
    final entries = await _storage.readAll();
    return [
      for (final entry in entries.entries)
        if (entry.key.startsWith(_prefix))
          DbConnection.fromJson(jsonDecode(entry.value)),
    ];
  }

  Future<void> save(DbConnection connection) => _storage.write(
    key: '$_prefix${connection.id}',
    value: jsonEncode(connection.toJson()),
  );

  Future<void> delete(String id) => _storage.delete(key: '$_prefix$id');
}
