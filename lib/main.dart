import 'dart:io';

import 'package:flutter/material.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'screens/home_screen.dart';
import 'screens/exercise1_screen.dart';
import 'screens/exercise2_screen.dart';
import 'screens/exercise3_screen.dart';
import 'screens/exercise4_screen.dart';

void main() {
  if (Platform.isLinux || Platform.isWindows || Platform.isMacOS) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Exercícios Flutter',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF6C63FF)),
        useMaterial3: true,
      ),
      initialRoute: '/',
      routes: {
        '/': (context) => const HomeScreen(),
        '/exercicio1': (context) => const Exercise1Screen(),
        '/exercicio2': (context) => const Exercise2Screen(),
        '/exercicio3': (context) => const Exercise3Screen(),
        '/exercicio4': (context) => const Exercise4Screen(),
      },
    );
  }
}