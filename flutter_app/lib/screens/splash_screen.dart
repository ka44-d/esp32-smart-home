import 'dart:async';
import 'package:flutter/material.dart';
import '../theme.dart';
import 'home_screen.dart';

class SplashScreen extends StatefulWidget {
  final VoidCallback onToggleTheme;
  final ThemeMode mode;
  const SplashScreen({super.key, required this.onToggleTheme, required this.mode});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    Timer(const Duration(seconds: 2), () {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(MaterialPageRoute(
          builder: (_) => HomeScreen(
              onToggleTheme: widget.onToggleTheme, mode: widget.mode)));
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: [Color(0xFF00695C), Color(0xFF00897B), kAccent],
          ),
        ),
        child: const Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            CircleAvatar(
              radius: 56,
              backgroundColor: Colors.white24,
              child: Icon(Icons.home_rounded, size: 64, color: Colors.white),
            ),
            SizedBox(height: 20),
            Text('Smart Home',
                style: TextStyle(
                    fontSize: 36,
                    fontWeight: FontWeight.bold,
                    color: Colors.white)),
            SizedBox(height: 8),
            Text('بيت ذكي - ESP32 + AI',
                style: TextStyle(fontSize: 17, color: Colors.white70)),
            SizedBox(height: 28),
            CircularProgressIndicator(color: Colors.white),
          ]),
        ),
      ),
    );
  }
}
