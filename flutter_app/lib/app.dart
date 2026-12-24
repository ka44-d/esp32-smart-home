import 'package:flutter/material.dart';
import 'screens/splash_screen.dart';
import 'theme.dart';

class SmartHomeApp extends StatefulWidget {
  const SmartHomeApp({super.key});
  @override
  State<SmartHomeApp> createState() => _SmartHomeAppState();
}

class _SmartHomeAppState extends State<SmartHomeApp> {
  ThemeMode _mode = ThemeMode.system;

  void _toggleTheme() {
    setState(() {
      final isDark = _mode == ThemeMode.dark ||
          (_mode == ThemeMode.system &&
              WidgetsBinding.instance.platformDispatcher.platformBrightness ==
                  Brightness.dark);
      _mode = isDark ? ThemeMode.light : ThemeMode.dark;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Smart Home',
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      themeMode: _mode,
      builder: (_, child) =>
          Directionality(textDirection: TextDirection.rtl, child: child!),
      home: SplashScreen(onToggleTheme: _toggleTheme, mode: _mode),
    );
  }
}
