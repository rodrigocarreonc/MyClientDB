import 'package:flutter/material.dart';
import 'package:myclientdb/model/connection_storage.dart';
import 'package:myclientdb/model/mysql_service.dart';
import 'package:myclientdb/view/app_colors.dart';
import 'package:myclientdb/view/connection_list_screen.dart';
import 'package:myclientdb/viewmodel/connection_list_viewmodel.dart';
import 'package:provider/provider.dart';

void main() {
  runApp(MyApp(mysqlService: MysqlService()));
}

class MyApp extends StatelessWidget {
  final MysqlService mysqlService;
  const MyApp({super.key, required this.mysqlService});

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    // Above MaterialApp so the form route can reach it too.
    return ChangeNotifierProvider(
      create: (_) =>
          ConnectionListViewModel(ConnectionStorage(), mysqlService)..load(),
      child: MaterialApp(
        title: 'MyClientDB',
        // Follows the system setting: themeMode is ThemeMode.system by default.
        theme: _theme(AppColors.light, Brightness.light),
        darkTheme: _theme(AppColors.dark, Brightness.dark),
        home: const ConnectionListScreen(),
      ),
    );
  }

  static ThemeData _theme(AppColors colors, Brightness brightness) => ThemeData(
    colorScheme: ColorScheme.fromSeed(
      seedColor: colors.blue,
      brightness: brightness,
      primary: colors.blue,
      onPrimary: colors.onAccent,
    ),
    scaffoldBackgroundColor: colors.background,
    appBarTheme: AppBarTheme(backgroundColor: colors.background),
  );
}
