import 'package:flutter/material.dart';
import 'widgets/glass_nav_bar.dart';
import '../home/home_screen.dart';
import '../map/map_screen.dart';
import '../profile/profile_screen.dart';
import '../reviews/reviews_screen.dart';

/// 🏗️ AppShell
/// Main app shell with bottom navigation and IndexedStack for tab persistence
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _currentIndex = 0;

  // Tab order matches the prototype: Home / Map / Reviews / Profile.
  // (Search didn't disappear: it now lives as a search bar inside Home,
  // just like in appPresentacion.html.)
  final List<Widget> _screens = [
    const HomeScreen(),
    const MapScreen(),
    const ReviewsScreen(),
    const ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _screens,
      ),

      // Floating Glass Bottom Navigation
      bottomNavigationBar: GlassBottomNavBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
      ),

      // Custom page transitions for details screen
      // Routes are handled in main.dart
    );
  }
}