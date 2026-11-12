class DbConnection {
  final String host;
  final int port;
  final String user;
  final String password;
  final bool secure;

  DbConnection({
    required this.host,
    required this.port,
    required this.user,
    required this.password,
    this.secure = true,
  });
}
