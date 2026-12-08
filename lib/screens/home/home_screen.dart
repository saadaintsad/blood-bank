import 'package:flutter/material.dart';

import '../../theme/spacing.dart';
import '../../utils/constants.dart';
import '../../widgets/app_logo.dart';
import '../../widgets/articles_link_card.dart';
import '../../widgets/home_footer.dart';
import '../../widgets/home_hero.dart';
import '../../widgets/section_header.dart';
import '../../widgets/step_card.dart';
import '../../widgets/trust_point.dart';
import 'home_content.dart';
import 'widgets/home_actions.dart';
import 'widgets/home_donor_card.dart';

/// The Home screen. Anyone can see it, logged in or not. Logged-in users
/// see it as the first tab of the bottom navigation (MainShell).
///
/// It explains what Reddify does and shows the main actions. Which
/// actions appear depends on login state (see HomeActions).
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // No actions here: logged-in users move around with the bottom
      // navigation (MainShell), and log out in Settings.
      appBar: AppBar(title: const AppLogo(onDark: true)),
      // SingleChildScrollView + Column, because this page is a short,
      // fixed set of sections (not a long list that needs ListView.builder).
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const HomeHero(card: HomeDonorCard(), actions: HomeActions()),
            _buildHowItWorks(),
            const SizedBox(height: AppSpacing.lg),
            _buildWhyReddify(),
            const SizedBox(height: AppSpacing.lg),
            _buildLearnMore(),
            const SizedBox(height: AppSpacing.xxl),
            const HomeFooter(),
          ],
        ),
      ),
    );
  }

  /// "How it works": three connected steps.
  Widget _buildHowItWorks() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md + 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(title: 'How it works'),
          const SizedBox(height: AppSpacing.md),
          // A for-loop with an index, so we know which step is the last.
          for (var i = 0; i < howItWorksSteps.length; i++)
            StepCard(
              step: howItWorksSteps[i],
              isLast: i == howItWorksSteps.length - 1,
            ),
        ],
      ),
    );
  }

  /// "Why Reddify": three trust points inside one card.
  Widget _buildWhyReddify() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: AppSpacing.xs),
            child: SectionHeader(title: 'Why ${AppStrings.appName}'),
          ),
          const SizedBox(height: AppSpacing.sm),
          Card(
            child: Column(
              children: [
                for (var i = 0; i < trustPoints.length; i++) ...[
                  // A divider between points, but not before the first one.
                  if (i > 0) const Divider(indent: 72),
                  TrustPoint(point: trustPoints[i]),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// "Learn more": a link to the articles on bloodbank.org.bd.
  Widget _buildLearnMore() {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: AppSpacing.xs),
            child: SectionHeader(title: 'Learn more'),
          ),
          SizedBox(height: AppSpacing.sm),
          ArticlesLinkCard(),
        ],
      ),
    );
  }
}
