import 'package:flutter/material.dart';
import 'package:labassignmentasistentapp/Provider/AssignmentProvider.dart';

import 'package:labassignmentasistentapp/screen/SplashScreen.dart';
import 'package:provider/provider.dart';

void main() {
  runApp(
    ChangeNotifierProvider(
      create: (_) => AssignmentProvider(),
      child: const AssignmentApp(),
    ),
  );
}

class AssignmentApp extends StatelessWidget {
  const AssignmentApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Lab Assignment Manager - CClMS',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
        fontFamily: 'Roboto',
      ),
      home: const SplashScreen(),
    );
  }
}
