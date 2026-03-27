import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'screens/generator_screen.dart';
import 'screens/metrics_screen.dart';
import 'screens/catalog_screen.dart';
import 'screens/health_screen.dart';

void main() {
  runApp(const AugratApp());
}

class AugratApp extends StatelessWidget {
  const AugratApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AUGRAT — Enterprise Bug Generator',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF00E5A0),
          brightness: Brightness.dark,
          surface: const Color(0xFF0F1117),
          surfaceContainerHighest: const Color(0xFF1A1D27),
        ),
        scaffoldBackgroundColor: const Color(0xFF0F1117),
        cardColor: const Color(0xFF1A1D27),
        useMaterial3: true,
        textTheme: GoogleFonts.interTextTheme(ThemeData.dark().textTheme),
      ),
      home: const RootShell(),
    );
  }
}

class RootShell extends StatefulWidget {
  const RootShell({super.key});
  @override
  State<RootShell> createState() => _RootShellState();
}

class _RootShellState extends State<RootShell> {
  int _currentIndex = 0;

  final List<Widget> _screens = const [
    GeneratorScreen(),
    MetricsScreen(),
    CatalogScreen(),
    HealthScreen(),
  ];

  final List<NavigationDestination> _destinations = const [
    NavigationDestination(
      icon: Icon(Icons.flash_on_outlined),
      selectedIcon: Icon(Icons.flash_on),
      label: 'Generator',
    ),
    NavigationDestination(
      icon: Icon(Icons.bar_chart_outlined),
      selectedIcon: Icon(Icons.bar_chart),
      label: 'Metrics',
    ),
    NavigationDestination(
      icon: Icon(Icons.bug_report_outlined),
      selectedIcon: Icon(Icons.bug_report),
      label: 'Catalog',
    ),
    NavigationDestination(
      icon: Icon(Icons.monitor_heart_outlined),
      selectedIcon: Icon(Icons.monitor_heart),
      label: 'Health',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _screens,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (i) => setState(() => _currentIndex = i),
        destinations: _destinations,
        backgroundColor: const Color(0xFF14171F),
        indicatorColor: const Color(0xFF00E5A0).withOpacity(0.15),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        height: 70,
      ),
    );
  }
}
