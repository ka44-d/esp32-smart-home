import 'package:flutter/material.dart';
import '../logic/home_controller.dart';
import 'ai_screen.dart';
import 'control_screen.dart';
import 'dashboard_screen.dart';
import 'statistics_screen.dart';

class HomeScreen extends StatefulWidget {
  final VoidCallback onToggleTheme;
  final ThemeMode mode;
  const HomeScreen({super.key, required this.onToggleTheme, required this.mode});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final c = HomeController();

  @override
  void initState() {
    super.initState();
    c.onMessage = (text) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(text)));
    };
    c.start();
  }

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) => Scaffold(
        appBar: AppBar(
          title: const Text('بيتي الذكي'),
          actions: [
            Icon(Icons.circle,
                size: 12, color: c.online ? Colors.green : Colors.grey),
            IconButton(
              tooltip: isDark ? 'الوضع الفاتح' : 'الوضع الليلي',
              icon: Icon(isDark ? Icons.light_mode : Icons.dark_mode),
              onPressed: widget.onToggleTheme,
            ),
          ],
        ),
        body: AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          child: KeyedSubtree(
            key: ValueKey(c.tab),
            child: switch (c.tab) {
              0 => DashboardScreen(c: c),
              1 => ControlScreen(c: c),
              2 => StatisticsScreen(c: c),
              _ => AiScreen(c: c),
            },
          ),
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: c.tab,
          onDestinationSelected: c.selectTab,
          destinations: const [
            NavigationDestination(icon: Icon(Icons.dashboard), label: 'الرئيسية'),
            NavigationDestination(
                icon: Icon(Icons.settings_remote), label: 'التحكم'),
            NavigationDestination(
                icon: Icon(Icons.bar_chart), label: 'الإحصائيات'),
            NavigationDestination(
                icon: Icon(Icons.psychology), label: 'التحليل'),
          ],
        ),
      ),
    );
  }
}
