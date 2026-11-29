import 'package:flutter/material.dart';

import 'widgets/open_requests_list.dart';

/// Open Requests: open blood requests in the donor's district, the ones
/// their blood group can give to first ("Blood requests" in
/// docs/requirements.md).
///
/// Layout only. The list is OpenRequestsList; the state lives in
/// OpenRequestsProvider (made in app_pages.dart). In the app donors
/// usually reach it inside the Requests tab (RequestsTabScreen).
class OpenRequestsScreen extends StatelessWidget {
  const OpenRequestsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Open Requests')),
      body: const OpenRequestsList(),
    );
  }
}
