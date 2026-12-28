import 'package:flutter/material.dart';
import 'package:myclientdb/model/db_connection.dart';

enum AppColors {
  light(
    background: Color(0xFFF6F8FA),
    surface: Color(0xFFFFFFFF),
    border: Color(0xFFD1D9E0),
    text: Color(0xFF1F2328),
    muted: Color(0xFF59636E),
    blue: Color(0xFF0969DA),
    onAccent: Color(0xFFFFFFFF),
    dotRing: Color(0xFF9CC2FA),
    red: Color(0xFFCF222E),
    amber: Color(0xFF9A6700),
    green: Color(0xFF1A7F37),
    teal: Color(0xFF0E7490),
  ),
  dark(
    background: Color(0xFF0D1117),
    surface: Color(0xFF151B23),
    border: Color(0xFF3D444D),
    text: Color(0xFFF0F6FC),
    muted: Color(0xFF9198A1),
    blue: Color(0xFF4493F8),
    onAccent: Color(0xFF0D1117),
    dotRing: Color(0xFF264F87),
    red: Color(0xFFF85149),
    amber: Color(0xFFD29922),
    green: Color(0xFF3FB950),
    teal: Color(0xFF39C5CF),
  );

  const AppColors({
    required this.background,
    required this.surface,
    required this.border,
    required this.text,
    required this.muted,
    required this.blue,
    required this.onAccent,
    required this.dotRing,
    required this.red,
    required this.amber,
    required this.green,
    required this.teal,
  });

  /// The palette of the active theme.
  static AppColors of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;

  final Color background;

  /// Cards, fields and buttons, over [background].
  final Color surface;
  final Color border;
  final Color text;
  final Color muted;
  final Color blue;

  /// Text and icons over a [blue] or [green] fill.
  final Color onAccent;
  final Color dotRing;
  final Color red;
  final Color amber;
  final Color green;
  final Color teal;
}

extension EnvironmentColor on Environment {
  Color colorIn(AppColors colors) => switch (this) {
    Environment.production => colors.red,
    Environment.staging => colors.amber,
    Environment.development => colors.green,
    Environment.testing => colors.teal,
  };
}
