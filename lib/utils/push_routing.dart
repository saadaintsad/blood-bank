import '../models/push_message.dart';

/// Where tapping a push takes the user.
enum PushDestination {
  /// The request's details (pass the request id as the route argument).
  requestDetails,

  /// The Dashboard tab, where "Did you donate?" is answered.
  dashboard,
}

/// Request alerts and plain "closed" pushes open the request. Anything
/// that asks "Did you donate?" opens the Dashboard, where the answer goes.
PushDestination destinationFor(PushMessage message) {
  switch (message.kind) {
    case PushKind.newRequest:
    case PushKind.emergency:
    case PushKind.requestClosed:
      return PushDestination.requestDetails;
    case PushKind.closedAsk:
    case PushKind.donateQuestion:
    case PushKind.donateReminder:
      return PushDestination.dashboard;
  }
}
