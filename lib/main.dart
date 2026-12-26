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
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(
            seedColor: AppColors.blue,
            primary: AppColors.blue,
          ),
          scaffoldBackgroundColor: AppColors.background,
          appBarTheme: const AppBarTheme(backgroundColor: AppColors.background),
        ),
        home: const ConnectionListScreen(),
      ),
    );
  }
}
