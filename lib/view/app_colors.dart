import 'package:flutter/material.dart';
import 'package:myclientdb/model/db_connection.dart';

abstract final class AppColors {
  static const background = Color(0xFFF6F8FA);
  static const border = Color(0xFFD1D9E0);
  static const text = Color(0xFF1F2328);
  static const muted = Color(0xFF59636E);
  static const blue = Color(0xFF0969DA);
  static const dotRing = Color(0xFF9CC2FA);
  static const red = Color(0xFFCF222E);
  static const amber = Color(0xFF9A6700);
  static const green = Color(0xFF1A7F37);
  static const teal = Color(0xFF0E7490);
}

extension EnvironmentColor on Environment {
  Color get color => switch (this) {
    Environment.production => AppColors.red,
    Environment.staging => AppColors.amber,
    Environment.development => AppColors.green,
    Environment.testing => AppColors.teal,
  };
}
