import 'package:flutter/material.dart';
import 'big_screen.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Change this based on where you run:
    // Android emulator: http://10.0.2.2:3000/items
    // Desktop / Web: http://localhost:3000/items
    const url = "http://localhost:3000/items";

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Big JSON Demo',
      theme: ThemeData(useMaterial3: true),
      home: const BigScreen(url: url),
    );
  }
}
