/// The kinds of push notification the server sends. Each name matches
/// `push_events.kind` in supabase/migrations/20261204000000_push.sql.
enum PushKind {
  /// A request was posted that this donor can give to.
  newRequest('new_request'),

  /// The poster sent an Emergency Alert to their district.
  emergency('emergency'),

  /// A request the donor was interested in was closed.
  requestClosed('request_closed'),

  /// Marked Fulfilled: closed, plus "Did you donate?" in the same push.
  closedAsk('closed_ask'),

  /// "Did you successfully donate blood?"
  donateQuestion('donate_question'),

  /// The one reminder for that question.
  donateReminder('donate_reminder');

  const PushKind(this.wireName);

  /// The name used in the push data and the database.
  final String wireName;

  /// The kind called [name], or null for a name this app version doesn't
  /// know (an older app getting a newer server's push).
  static PushKind? fromWireName(String? name) {
    for (final kind in PushKind.values) {
      if (kind.wireName == name) return kind;
    }
    return null;
  }
}

/// One push notification, as the app sees it.
class PushMessage {
  const PushMessage({
    required this.kind,
    required this.requestId,
    this.title,
    this.body,
  });

  final PushKind kind;

  /// The request the push is about.
  final String requestId;

  /// The text shown in the notification (null if the push had none).
  final String? title;
  final String? body;

  /// Reads a push from its data (`{type, request_id}`, set by
  /// supabase/functions/send-push/messages.ts). Returns null when the data
  /// isn't a push this app understands, so it is simply ignored.
  static PushMessage? fromData(
    Map<String, dynamic> data, {
    String? title,
    String? body,
  }) {
    final kind = PushKind.fromWireName(data['type'] as String?);
    final requestId = data['request_id'];
    if (kind == null || requestId is! String || requestId.isEmpty) {
      return null;
    }
    return PushMessage(
      kind: kind,
      requestId: requestId,
      title: title,
      body: body,
    );
  }
}
