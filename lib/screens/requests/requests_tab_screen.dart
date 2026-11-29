import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../providers/main_tab_provider.dart';
import 'widgets/my_requests_list.dart';
import 'widgets/open_requests_list.dart';

/// The Requests tab of the bottom navigation.
///
/// Everyone sees My Requests. Donors also get two tabs under the app bar,
/// "My Requests" and "Open Requests", to switch between their own
/// requests and open requests in their district.
///
/// Layout only. app_pages.dart creates MyRequestsProvider (and for donors
/// OpenRequestsProvider) above this screen.
class RequestsTabScreen extends StatelessWidget {
  const RequestsTabScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final isDonor = auth.currentUser?.isDonor ?? false;

    final postButton = IconButton(
      icon: const Icon(Icons.add),
      tooltip: 'Post Request',
      onPressed: () => postRequestFromMyRequests(context),
    );

    if (!isDonor) {
      return Scaffold(
        appBar: AppBar(title: const Text('My Requests'), actions: [postButton]),
        body: const MyRequestsList(),
      );
    }

    final startOnOpen =
        context.read<MainTabProvider>().requestsView == RequestsView.open;

    // DefaultTabController links the TabBar (the two labels) with the
    // TabBarView (the two pages) below it, so tapping or swiping either
    // one moves both.
    return DefaultTabController(
      length: 2,
      initialIndex: startOnOpen ? 1 : 0,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Requests'),
          actions: [postButton],
          // Short labels, so long district names never overflow the tab;
          // the Open list's own header names the district.
          bottom: const TabBar(
            tabs: [
              Tab(text: 'My Requests'),
              Tab(text: 'Open Requests'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [MyRequestsList(), OpenRequestsList()],
        ),
      ),
    );
  }
}
