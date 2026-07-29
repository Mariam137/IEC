import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../router/app_router.dart';
import 'app_bottom_nav.dart';

/// Hosts the three persistent tabs (Home, Progress, Profile) inside a
/// [StatefulShellRoute] IndexedStack. The "Practice" nav destination is
/// visually part of the bottom bar but pushes the full-screen Practice
/// Setup flow instead of behaving like a fourth persistent tab.
class MainShell extends StatelessWidget {
  const MainShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: AppBottomNav(
        currentIndex: _bottomNavIndexFor(navigationShell.currentIndex),
        onDestinationSelected: (index) =>
            _onDestinationSelected(context, index),
      ),
    );
  }

  // Shell branches are [Home, Progress, Profile] => bottom nav indices
  // [0, 2, 3]. Index 1 (Practice) is handled separately below.
  int _bottomNavIndexFor(int branchIndex) {
    switch (branchIndex) {
      case 0:
        return 0;
      case 1:
        return 2;
      case 2:
        return 3;
      default:
        return 0;
    }
  }

  void _onDestinationSelected(BuildContext context, int bottomNavIndex) {
    switch (bottomNavIndex) {
      case 0:
        navigationShell.goBranch(0);
        break;
      case 1:
        context.push(AppRoutes.practiceSetup);
        break;
      case 2:
        navigationShell.goBranch(1);
        break;
      case 3:
        navigationShell.goBranch(2);
        break;
    }
  }
}
