/// Splits SQL into comments, strings, numbers and words; the rest is skipped.
final sqlToken = RegExp(
  r'(?<comment>--(?=\s|$)[^\n]*|#[^\n]*|/\*[\s\S]*?(?:\*/|$))'
  r"|(?<string>'(?:[^'\\]|\\[\s\S])*(?:'|$)"
  r'|"(?:[^"\\]|\\[\s\S])*(?:"|$)'
  r'|`[^`]*(?:`|$))'
  r'|(?<number>\b\d+(?:\.\d+)?\b)'
  r'|(?<word>[A-Za-z_]\w*)',
);

/// The SQL without comments or the contents of its strings.
String bareSql(String sql) => sql.replaceAllMapped(sqlToken, (match) {
  final token = match as RegExpMatch;
  if (token.namedGroup('comment') != null) return ' ';
  if (token.namedGroup('string') != null) return "''";
  return token[0]!;
}).trim();

bool hasMultipleStatements(String sql) =>
    RegExp(r';\s*[^\s;]').hasMatch(bareSql(sql));

/// Whether it can change the current database or the lists of the explorer.
bool changesSchema(String sql) => RegExp(
  r'^(use|create|drop|alter|rename)\b',
  caseSensitive: false,
).hasMatch(bareSql(sql));

/// Whether it can leave something in the session that a new one would not have.
bool changesSession(String sql) => RegExp(
  r'^(begin|start|set|lock|prepare|create\s+temporary)\b',
  caseSensitive: false,
).hasMatch(bareSql(sql));

/// Whether it only reads. When in doubt the answer is no.
bool isReadOnly(String sql) {
  final bare = bareSql(sql).toLowerCase();
  // A WITH can also lead to an UPDATE or a DELETE.
  if (bare.startsWith(RegExp(r'with\b'))) {
    return !bare.contains(RegExp(r'\b(update|delete)\b'));
  }
  return bare.startsWith(
    RegExp(r'[(\s]*(select|show|describe|desc|explain|use)\b'),
  );
}
