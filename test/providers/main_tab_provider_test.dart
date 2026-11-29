import 'package:bloodbank/providers/main_tab_provider.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('starts on Home', () {
    final tabs = MainTabProvider();

    expect(tabs.tab, AppTab.home);
    expect(tabs.requestsView, RequestsView.mine);
  });

  test('select changes the tab and tells listeners', () {
    final tabs = MainTabProvider();
    var notified = 0;
    tabs.addListener(() => notified++);

    tabs.select(AppTab.findBlood);

    expect(tabs.tab, AppTab.findBlood);
    expect(notified, 1);
  });

  test('the Requests tab can open on Open Requests', () {
    final tabs = MainTabProvider()
      ..select(AppTab.requests, requestsView: RequestsView.open);

    expect(tabs.tab, AppTab.requests);
    expect(tabs.requestsView, RequestsView.open);

    // Selecting it again without a view goes back to My Requests.
    tabs.select(AppTab.requests);
    expect(tabs.requestsView, RequestsView.mine);
  });

  test('every select is a new visit, even of the same tab', () {
    final tabs = MainTabProvider();
    final first = tabs.visit;

    tabs.select(AppTab.findBlood);
    tabs.select(AppTab.findBlood);

    // A new visit rebuilds the page, so it loads fresh data.
    expect(tabs.visit, first + 2);
  });

  test('reset goes back to Home', () {
    final tabs = MainTabProvider()..select(AppTab.dashboard);

    tabs.reset();

    expect(tabs.tab, AppTab.home);
  });
}
