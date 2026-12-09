import 'package:flutter/material.dart';

import 'screens/lock_screen.dart';

void main() {
  runApp(const GkLtddApp());
}

class GkLtddApp extends StatelessWidget {
  const GkLtddApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'GK LTDD',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.indigo),
      home: const LockScreen(),
    );
  }
}
