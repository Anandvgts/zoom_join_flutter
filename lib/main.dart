import 'package:flutter/material.dart';
import 'screens/sdk_selection_screen.dart';

void main() {
  runApp(const ZoomJoinApp());
}

class ZoomJoinApp extends StatelessWidget {
  const ZoomJoinApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Join Meeting',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF2D8CFF),
          brightness: Brightness.light,
        ),
        useMaterial3: true,
        inputDecorationTheme: InputDecorationTheme(
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        ),
      ),
      home: const SdkSelectionScreen(),
    );
  }
}
