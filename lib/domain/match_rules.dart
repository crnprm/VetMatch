import '../data/models/match_request.dart';

/// A rejected request can be sent again after this long (PLAN.md).
const resendWait = Duration(days: 30);

/// Spam windows and limits (PLAN.md, "İstek spam'i").
const pairWindow = Duration(minutes: 3);
const ownerWindow = Duration(minutes: 10);
const pairSpamLimit = 5;
const ownerSpamLimit = 15;

/// Whether a request for a pet pair can be sent over [existing], the old
/// request of the same pair (null if there is none). Blocking is checked
/// separately.
bool canSend(MatchRequest? existing, DateTime now) => switch (existing?.status) {
      null || MatchStatus.cancelled || MatchStatus.withdrawn => true,
      MatchStatus.pending || MatchStatus.accepted => false,
      MatchStatus.rejected => existing!.resendAllowed ||
          now.isAfter(existing.rejectedAt!.add(resendWait)),
    };

/// The send counter after one more send. [newWindow] means the window
/// starts now; otherwise it keeps [windowStart].
({int count, bool newWindow}) nextSendCount({
  required int? count,
  required DateTime? windowStart,
  required DateTime now,
  required Duration window,
}) {
  if (count == null || windowStart == null || now.isAfter(windowStart.add(window))) {
    return (count: 1, newWindow: true);
  }
  return (count: count + 1, newWindow: false);
}

/// Whether the sender lands in the receiver's spam box with this send.
bool isSpam({required int pairCount, required int ownerCount}) =>
    pairCount >= pairSpamLimit || ownerCount >= ownerSpamLimit;
