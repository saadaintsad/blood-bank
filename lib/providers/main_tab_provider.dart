import 'package:flutter/foundation.dart';

/// The tabs of the bottom navigation bar, in the order they appear.
enum AppTab { home, findBlood, requests, dashboard }

/// The two lists inside the Requests tab (donors see both).
enum RequestsView {
  /// The user's own requests (My Requests).
  mine,

  /// Open requests in the donor's district (Open Requests).
  open,
}

/// Which bottom-navigation tab is showing, for logged-in users.
///
/// It lives above MaterialApp (app.dart), so any screen, even one pushed
/// on top of the tabs, can switch tabs with showTab (utils/navigation.dart).
class MainTabProvider extends ChangeNotifier {
  AppTab _tab = AppTab.home;
  RequestsView _requestsView = RequestsView.mine;
  int _visit = 0;

  /// The selected tab.
  AppTab get tab => _tab;

  /// Which list the Requests tab opens on.
  RequestsView get requestsView => _requestsView;

  /// Goes up by one on every [select], even of the tab already showing.
  /// MainShell uses it as a key, so the tab's page (and its provider) is
  /// built fresh and loads up-to-date data each time.
  int get visit => _visit;

  /// Shows [tab]. For the Requests tab, [requestsView] picks the list.
  void select(AppTab tab, {RequestsView requestsView = RequestsView.mine}) {
    _tab = tab;
    _requestsView = requestsView;
    _visit++;
    notifyListeners();
  }

  /// Back to Home, e.g. on log out, so the next login starts there.
  void reset() => select(AppTab.home);
}
