import 'package:flutter/material.dart';
import 'package:myclientdb/model/mysql_service.dart';
import 'package:myclientdb/view/connection_screen.dart';
import 'package:myclientdb/viewmodel/connection_viewmodel.dart';
import 'package:provider/provider.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MyClientDB',
      theme: ThemeData.dark(),
      home: ChangeNotifierProvider(
        create: (_) => ConnectionViewModel(MysqlService()),
        child: const ConnectionScreen(),
      ),
    );
  }
}
