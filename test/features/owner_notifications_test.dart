import 'package:flutter_test/flutter_test.dart';
import 'package:vetmatch/data/models/health_record.dart';
import 'package:vetmatch/data/models/match_request.dart';
import 'package:vetmatch/data/models/transfer_request.dart';
import 'package:vetmatch/features/notifications/owner_notifications.dart';

final day1 = DateTime(2026, 11, 1);
final day2 = DateTime(2026, 11, 2);
final day3 = DateTime(2026, 11, 3);

HealthRecord record(String id, HealthStatus status, {DateTime? approvedAt}) => HealthRecord(
      id: id,
      petId: 'pet1',
      ownerId: 'me',
      testType: 'hcm_echo',
      vetId: 'vet1',
      clinicId: 'clinic1',
      status: status,
      createdAt: day1,
      approvedAt: approvedAt,
      rejectionReason: status == HealthStatus.rejected ? 'Okunmuyor' : null,
    );

MatchRequest request(String from, String to, MatchStatus status, DateTime at) => MatchRequest(
      fromPetId: from,
      toPetId: to,
      fromOwnerId: from == 'pet1' ? 'me' : 'other',
      toOwnerId: to == 'pet1' ? 'me' : 'other',
      status: status,
      createdAt: at,
      resendAllowed: false,
      sendCount: 1,
      windowStart: at,
    );

void main() {
  test('only decided records, open incoming requests, accepted outgoing ones and '
      'transfers become notifications', () {
    final list = buildOwnerNotifications(
      records: [
        record('r1', HealthStatus.approved, approvedAt: day2),
        record('r2', HealthStatus.rejected),
        record('r3', HealthStatus.pending),
        record('r4', HealthStatus.withdrawn),
      ],
      incoming: [
        request('pet9', 'pet1', MatchStatus.pending, day3),
        request('pet8', 'pet1', MatchStatus.rejected, day3),
      ],
      outgoing: [
        request('pet1', 'pet7', MatchStatus.accepted, day1),
        request('pet1', 'pet6', MatchStatus.pending, day1),
      ],
      transfers: [
        TransferRequest(
          petId: 'pet5',
          fromOwnerId: 'other',
          toOwnerId: 'me',
          status: TransferStatus.pending,
          createdAt: day2,
        ),
      ],
    );

    expect(list.map((n) => n.kind), [
      NotificationKind.matchRequest, // day 3
      NotificationKind.approved, // day 2
      NotificationKind.transfer, // day 2
      NotificationKind.rejected, // no time, sorted by upload day 1
      NotificationKind.matchAccepted, // no time, sorted by send day 1
    ]);
    expect(list.first.petId, 'pet1');
    expect(list.first.otherPetId, 'pet9');
    expect(list.where((n) => n.showTime).map((n) => n.kind), [
      NotificationKind.matchRequest,
      NotificationKind.approved,
      NotificationKind.transfer,
    ]);
  });

  test('keys are stable and differ per event', () {
    List<String> keys(DateTime sent) => buildOwnerNotifications(
          records: [record('r1', HealthStatus.approved, approvedAt: day2)],
          incoming: [request('pet9', 'pet1', MatchStatus.pending, sent)],
          outgoing: const [],
          transfers: const [],
        ).map((n) => n.key).toList();

    expect(keys(day1), keys(day1));
    // A resent request is a new event.
    expect(keys(day1).toSet().intersection(keys(day3).toSet()).length, 1);
  });
}
