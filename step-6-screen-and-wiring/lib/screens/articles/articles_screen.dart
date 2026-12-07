import 'package:flutter/material.dart';

import 'widgets/blood_banks_tab.dart';
import 'widgets/guide_tab.dart';
import 'widgets/news_tab.dart';

/// Articles: blood donation news (world and Bangladesh), links to blood
/// banks, and a guide to what to do before and after donating.
///
/// Anyone can open it, logged in or not. Layout only: app_pages.dart
/// creates the ArticlesProvider above this screen.
class ArticlesScreen extends StatelessWidget {
  const ArticlesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // DefaultTabController links the TabBar (the three labels) with the
    // TabBarView (the three pages), so tapping or swiping moves both.
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Articles'),
          // Short labels, so they fit on a 360 dp wide phone.
          bottom: const TabBar(
            tabs: [
              Tab(text: 'News'),
              Tab(text: 'Blood Banks'),
              Tab(text: 'Guide'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [NewsTab(), BloodBanksTab(), GuideTab()],
        ),
      ),
    );
  }
}
