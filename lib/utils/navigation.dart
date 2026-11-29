import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../providers/main_tab_provider.dart';

/// Closes every screen above the bottom navigation and shows [tab].
///
/// Use it instead of pushing Find Blood, My Requests or Open Requests:
/// those are tabs now, so pushing them would put a second copy on top.
/// Selecting a tab always builds it fresh, so it shows new data.
void showTab(
  BuildContext context,
  AppTab tab, {
  RequestsView requestsView = RequestsView.mine,
}) {
  // Read both before popping: the screen this context belongs to may be
  // one of those being closed.
  final tabs = context.read<MainTabProvider>();
  final navigator = Navigator.of(context);
  // popUntil keeps removing the top screen until the test is true.
  // route.isFirst is true for the bottom screen of the stack: the root
  // (Home when logged out, the tabs when logged in).
  navigator.popUntil((route) => route.isFirst);
  tabs.select(tab, requestsView: requestsView);
}

/// Closes every screen above the tabs after the user creates an account
/// or becomes a donor.
///
/// When [continueToFindBlood] is true it shows the Find Blood tab, because
/// the user started there (Home > Find Blood > Sign up). Otherwise Home.
void returnHomeAfterSignUp(
  BuildContext context, {
  bool continueToFindBlood = false,
}) {
  showTab(context, continueToFindBlood ? AppTab.findBlood : AppTab.home);
}

/// Logs out and goes back to the logged-out Home screen.
void logOutToHome(BuildContext context) {
  final auth = context.read<AuthProvider>();
  showTab(context, AppTab.home);
  // The root screen watches AuthProvider, so it swaps the tabs for the
  // logged-out Home as soon as this notifies.
  auth.logOut();
}

/// Where Post Request was opened from. It decides where the user lands
/// after posting. Pass it as `arguments` to AppRoutes.postRequest.
enum PostRequestOrigin {
  /// Post Request buttons on Home and the Dashboard. Goes on to the
  /// Requests tab (My Requests).
  home,

  /// My Requests' "+" button. Goes back to My Requests, which reloads.
  myRequests,

  /// The "Post a blood request to see numbers" banner on Find Blood or
  /// Donor details. Goes to a fresh Find Blood tab, which now fills in
  /// from the new request and shows phone numbers.
  contactBanner,
}

/// Moves on after a request is posted (see [PostRequestOrigin]).
void leavePostRequest(BuildContext context, PostRequestOrigin origin) {
  switch (origin) {
    case PostRequestOrigin.home:
      showTab(context, AppTab.requests);
    case PostRequestOrigin.myRequests:
      // `true` tells My Requests something changed.
      Navigator.of(context).pop(true);
    case PostRequestOrigin.contactBanner:
      // The old Find Blood loaded before the request existed; showTab
      // builds a new one that checks again.
      showTab(context, AppTab.findBlood);
  }
}
