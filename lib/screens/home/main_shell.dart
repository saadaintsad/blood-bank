import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app_pages.dart';
import '../../providers/auth_provider.dart';
import '../../providers/main_tab_provider.dart';
import 'home_screen.dart';

/// The bottom navigation for logged-in users: Home, Find Blood, Requests
/// and Dashboard.
///
/// Each tab is a whole screen with its own app bar, shown above the bar.
/// Screens opened from a tab (details, forms, Profile) are pushed on top
/// and cover the bar, the usual Android pattern.
class MainShell extends StatelessWidget {
  const MainShell({super.key});

  void _select(BuildContext context, int index) {
    final tab = AppTab.values[index];
    context.read<MainTabProvider>().select(tab);
    // Home's donor card shows the donor's status, which may have changed
    // on another tab (e.g. the Dashboard's availability switch).
    if (tab == AppTab.home) context.read<AuthProvider>().refreshDonorProfile();
  }

  @override
  Widget build(BuildContext context) {
    final tabs = context.watch<MainTabProvider>();

    return Scaffold(
      // KeyedSubtree with a key that changes on every visit makes Flutter
      // throw the old page away and build a new one, with a new provider
      // that loads fresh data.
      body: KeyedSubtree(
        key: ValueKey(tabs.visit),
        child: _pageFor(context, tabs.tab),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tabs.tab.index,
        onDestinationSelected: (index) => _select(context, index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(icon: Icon(Icons.search), label: 'Find Blood'),
          NavigationDestination(
            icon: Icon(Icons.bloodtype_outlined),
            selectedIcon: Icon(Icons.bloodtype),
            label: 'Requests',
          ),
          NavigationDestination(
            icon: Icon(Icons.space_dashboard_outlined),
            selectedIcon: Icon(Icons.space_dashboard),
            label: 'Dashboard',
          ),
        ],
      ),
    );
  }

  Widget _pageFor(BuildContext context, AppTab tab) {
    // A switch expression: picks one value for each enum case.
    return switch (tab) {
      AppTab.home => const HomeScreen(),
      AppTab.findBlood => buildFindBloodPage(context),
      AppTab.requests => buildRequestsTabPage(context),
      AppTab.dashboard => buildDashboardPage(context),
    };
  }
}
