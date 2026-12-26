enum Environment {
  production('Producción'),
  staging('Staging'),
  development('Desarrollo'),
  testing('Pruebas');

  final String label;
  const Environment(this.label);
}

class DbConnection {
  final String id;
  final String name;
  final String host;
  final int port;
  final String user;
  final String password;

  /// Default database; empty for none.
  final String database;
  final bool secure;
  final Environment environment;

  /// Last time the saved connection succeeded, by test or by opening it.
  DateTime? lastConnectedAt;

  DbConnection({
    required this.id,
    this.name = '',
    required this.host,
    required this.port,
    required this.user,
    required this.password,
    this.database = '',
    this.secure = true,
    this.environment = Environment.development,
    this.lastConnectedAt,
  });

  String get label => name.isEmpty ? '$user@$host' : name;

  DbConnection.fromJson(Map<String, dynamic> json)
    : id = json['id'],
      name = json['name'],
      host = json['host'],
      port = json['port'],
      user = json['user'],
      password = json['password'],
      secure = json['secure'],
      // Absent in connections saved before these fields existed.
      environment = Environment.values.byName(
        json['environment'] ?? Environment.development.name,
      ),
      lastConnectedAt = DateTime.tryParse(json['lastConnectedAt'] ?? ''),
      database = json['database'] ?? '';

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'host': host,
    'port': port,
    'user': user,
    'password': password,
    'database': database,
    'secure': secure,
    'environment': environment.name,
    'lastConnectedAt': lastConnectedAt?.toUtc().toIso8601String(),
  };
}
