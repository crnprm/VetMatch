import '../../data/models/health_record.dart';
import '../../data/models/match_request.dart';
import '../../data/models/transfer_request.dart';

/// Order also breaks ties between notifications with the same time.
enum NotificationKind { approved, rejected, matchRequest, matchAccepted, transfer }

/// Something an owner should hear about, built from existing data; nothing
/// is stored for it.
class OwnerNotification {
  const OwnerNotification({
    required this.key,
    required this.kind,
    required this.time,
    required this.showTime,
    required this.petId,
    this.otherPetId,
    this.otherUserId,
    this.record,
  });

  /// Stable id used to remember what has been seen.
  final String key;
  final NotificationKind kind;

  /// When it happened. For a rejection or an accepted request the data has no
  /// such time, so the upload or send time is used for sorting only.
  final DateTime time;
  final bool showTime;

  /// The owner's own pet it is about (the transferred pet for a transfer).
  final String petId;
  final String? otherPetId;
  final String? otherUserId;
  final HealthRecord? record;
}

/// Newest first.
List<OwnerNotification> buildOwnerNotifications({
  required List<HealthRecord> records,
  required List<MatchRequest> incoming,
  required List<MatchRequest> outgoing,
  required List<TransferRequest> transfers,
}) {
  final list = [
    for (final r in records)
      if (r.status == HealthStatus.approved)
        OwnerNotification(
          key: 'record:${r.id}:approved',
          kind: NotificationKind.approved,
          time: r.approvedAt ?? r.createdAt,
          showTime: r.approvedAt != null,
          petId: r.petId,
          record: r,
        )
      else if (r.status == HealthStatus.rejected)
        OwnerNotification(
          key: 'record:${r.id}:rejected',
          kind: NotificationKind.rejected,
          time: r.createdAt,
          showTime: false,
          petId: r.petId,
          record: r,
        ),
    for (final m in incoming)
      if (m.status == MatchStatus.pending)
        OwnerNotification(
          // A resent request is a new event.
          key: 'request:${m.id}:${m.createdAt.millisecondsSinceEpoch}',
          kind: NotificationKind.matchRequest,
          time: m.createdAt,
          showTime: true,
          petId: m.toPetId,
          otherPetId: m.fromPetId,
          otherUserId: m.fromOwnerId,
        ),
    for (final m in outgoing)
      if (m.status == MatchStatus.accepted)
        OwnerNotification(
          key: 'request:${m.id}:accepted',
          kind: NotificationKind.matchAccepted,
          time: m.createdAt,
          showTime: false,
          petId: m.fromPetId,
          otherPetId: m.toPetId,
          otherUserId: m.toOwnerId,
        ),
    for (final t in transfers)
      if (t.status == TransferStatus.pending)
        OwnerNotification(
          key: 'transfer:${t.petId}:${t.createdAt.millisecondsSinceEpoch}',
          kind: NotificationKind.transfer,
          time: t.createdAt,
          showTime: true,
          petId: t.petId,
          otherUserId: t.fromOwnerId,
        ),
  ];
  list.sort((a, b) {
    final byTime = b.time.compareTo(a.time);
    return byTime != 0 ? byTime : a.kind.index.compareTo(b.kind.index);
  });
  return list;
}
