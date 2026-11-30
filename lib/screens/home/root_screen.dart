import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../widgets/restoring_view.dart';
import 'home_screen.dart';
import 'main_shell.dart';

/// The first screen of the app (AppRoutes.home).
///
/// Logged out: the Home screen on its own, as before. Logged in: the
/// bottom navigation with its four tabs (MainShell). While a saved login
/// is being restored at start-up: a short loading screen.
class RootScreen extends StatelessWidget {
  const RootScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // context.select rebuilds this widget only when the chosen value
    // (logged in or not) changes, not on every AuthProvider change.
    final isLoggedIn = context.select<AuthProvider, bool>(
      (auth) => auth.isLoggedIn,
    );
    final isRestoring = context.select<AuthProvider, bool>(
      (auth) => auth.isRestoring,
    );
    // At start-up, wait until we know whether a saved login exists.
    if (isRestoring) return const RestoringView();
    return isLoggedIn ? const MainShell() : const HomeScreen();
  }
}
