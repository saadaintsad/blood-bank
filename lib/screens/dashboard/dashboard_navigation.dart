import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/dashboard_provider.dart';

/// Opens [route] from the Dashboard and refreshes the Dashboard when the
/// user comes back, because something may have changed there (a request
/// posted or closed, a donation added).
///
/// Navigator.pushNamed returns a Future that completes when the opened
/// screen closes, so `await` waits for the user to come back.
Future<void> openFromDashboard(
  BuildContext context,
  String route, {
  Object? arguments,
}) async {
  // Read the provider before the `await`: afterwards this widget may be
  // gone, and its context can't be used any more.
  final dashboard = context.read<DashboardProvider>();
  await Navigator.pushNamed(context, route, arguments: arguments);
  await dashboard.refresh();
}
