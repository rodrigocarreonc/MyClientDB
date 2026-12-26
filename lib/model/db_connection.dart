enum Environment {
  production('Producción'),
  staging('Staging'),
  development('Desarrollo');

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
  final bool secure;
  final Environment environment;

  DbConnection({
    required this.id,
    this.name = '',
    required this.host,
    required this.port,
    required this.user,
    required this.password,
    this.secure = true,
    this.environment = Environment.development,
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
      // Absent in connections saved before this field existed.
      environment = Environment.values.byName(
        json['environment'] ?? Environment.development.name,
      );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'host': host,
    'port': port,
    'user': user,
    'password': password,
    'secure': secure,
    'environment': environment.name,
  };
}
