import 'package:flutter/material.dart';

import 'db/app_db.dart';
import 'screens/home_screen.dart';

void main() {
  runApp(const MouseLabApp());
}

class MouseLabApp extends StatelessWidget {
  const MouseLabApp({super.key});

  @override
  Widget build(BuildContext context) {
    final db = AppDb();

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Lab Mouse',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
      ),
      home: HomeScreen(db: db),
    );
  }
}
