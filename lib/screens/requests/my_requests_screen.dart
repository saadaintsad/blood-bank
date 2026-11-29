import 'package:flutter/material.dart';

import 'widgets/my_requests_list.dart';

/// My Requests: the user's own blood requests with their status, and Mark
/// Fulfilled / Cancel for the open ones ("Blood requests" in
/// docs/requirements.md).
///
/// Layout only. The list is MyRequestsList; the state lives in
/// MyRequestsProvider (made in app_pages.dart). In the app it is usually
/// reached as the Requests tab (RequestsTabScreen).
class MyRequestsScreen extends StatelessWidget {
  const MyRequestsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Requests'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: 'Post Request',
            onPressed: () => postRequestFromMyRequests(context),
          ),
        ],
      ),
      body: const MyRequestsList(),
    );
  }
}
