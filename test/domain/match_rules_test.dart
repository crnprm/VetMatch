import 'package:flutter_test/flutter_test.dart';
import 'package:vetmatch/data/models/match_request.dart';
import 'package:vetmatch/domain/match_rules.dart';

void main() {
  final now = DateTime(2026, 11, 29, 12);

  MatchRequest request(MatchStatus status, {DateTime? rejectedAt, bool resendAllowed = false}) =>
      MatchRequest(
        fromPetId: 'a',
        toPetId: 'b',
        fromOwnerId: 'u1',
        toOwnerId: 'u2',
        status: status,
        createdAt: now.subtract(const Duration(days: 40)),
        rejectedAt: rejectedAt,
        resendAllowed: resendAllowed,
        sendCount: 1,
        windowStart: now.subtract(const Duration(days: 40)),
      );

  group('canSend', () {
    test('a first request can be sent', () {
      expect(canSend(null, now), isTrue);
    });

    test('not while pending or after accepted', () {
      expect(canSend(request(MatchStatus.pending), now), isFalse);
      expect(canSend(request(MatchStatus.accepted), now), isFalse);
    });

    test('cancelled and withdrawn can be resent at once', () {
      expect(canSend(request(MatchStatus.cancelled), now), isTrue);
      expect(canSend(request(MatchStatus.withdrawn), now), isTrue);
    });

    test('rejected waits 30 days', () {
      final r = request(MatchStatus.rejected, rejectedAt: now.subtract(const Duration(days: 29)));
      expect(canSend(r, now), isFalse);
      final old = request(MatchStatus.rejected, rejectedAt: now.subtract(const Duration(days: 31)));
      expect(canSend(old, now), isTrue);
    });

    test('rejected with resendAllowed can be resent at once', () {
      final r = request(MatchStatus.rejected,
          rejectedAt: now.subtract(const Duration(days: 1)), resendAllowed: true);
      expect(canSend(r, now), isTrue);
    });
  });

  group('nextSendCount', () {
    const window = Duration(minutes: 3);

    test('the first send opens a window', () {
      final c = nextSendCount(count: null, windowStart: null, now: now, window: window);
      expect(c.count, 1);
      expect(c.newWindow, isTrue);
    });

    test('inside the window the count goes up', () {
      final c = nextSendCount(
          count: 2, windowStart: now.subtract(const Duration(minutes: 2)), now: now, window: window);
      expect(c.count, 3);
      expect(c.newWindow, isFalse);
    });

    test('after the window the count starts again', () {
      final c = nextSendCount(
          count: 4, windowStart: now.subtract(const Duration(minutes: 4)), now: now, window: window);
      expect(c.count, 1);
      expect(c.newWindow, isTrue);
    });
  });

  group('isSpam', () {
    test('5 sends to a pet or 15 to an owner', () {
      expect(isSpam(pairCount: 4, ownerCount: 14), isFalse);
      expect(isSpam(pairCount: 5, ownerCount: 1), isTrue);
      expect(isSpam(pairCount: 1, ownerCount: 15), isTrue);
    });
  });
}
