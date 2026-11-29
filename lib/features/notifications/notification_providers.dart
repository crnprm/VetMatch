import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/health_record.dart';
import '../../data/models/notification_state.dart';
import '../../data/models/pet.dart';
import '../../providers/match_providers.dart';
import '../../providers/pet_providers.dart';
import '../../providers/repository_providers.dart';
import '../../providers/transfer_providers.dart';
import 'owner_notifications.dart';

/// Health records of all the signed-in owner's pets.
final _ownerRecordsProvider = StreamProvider<List<HealthRecord>>((ref) {
  final petIds = <String>[
    for (final p in ref.watch(myPetsProvider).value ?? const <Pet>[]) p.id,
  ];
  if (petIds.isEmpty) return Stream.value(const []);
  return ref.watch(healthRepositoryProvider).watchRecordsOfPets(petIds);
});

/// The owner's notifications, without the ones they deleted.
final ownerNotificationsProvider = Provider<List<OwnerNotification>>((ref) {
  final deleted = ref.watch(deletedNotificationsProvider);
  final all = buildOwnerNotifications(
    records: ref.watch(_ownerRecordsProvider).value ?? const [],
    incoming: ref.watch(incomingRequestsProvider).value ?? const [],
    outgoing: ref.watch(outgoingRequestsProvider).value ?? const [],
    transfers: ref.watch(incomingTransfersProvider).value ?? const [],
  );
  return [for (final n in all) if (!deleted.contains(n.key)) n];
});

/// Seen and deleted keys, stored in `users/{uid}/private/notifications`.
final _notificationStateProvider = StreamProvider<NotificationState>((ref) {
  final uid = ref.watch(authStateProvider).value;
  if (uid == null) return Stream.value(const NotificationState());
  return ref.watch(userRepositoryProvider).watchNotificationState(uid);
});

/// Keys of notifications already seen.
class SeenNotifications extends Notifier<Set<String>> {
  @override
  Set<String> build() => ref.watch(_notificationStateProvider).value?.seen ?? const {};

  void markSeen(Iterable<String> keys) {
    final uid = ref.read(authStateProvider).value;
    final fresh = [for (final k in keys) if (!state.contains(k)) k];
    if (uid == null || fresh.isEmpty) return;
    // Shown at once; the stored state follows.
    state = {...state, ...fresh};
    ref.read(userRepositoryProvider).markNotificationsSeen(uid, fresh);
  }
}

final seenNotificationsProvider =
    NotifierProvider<SeenNotifications, Set<String>>(SeenNotifications.new);

final unreadNotificationCountProvider = Provider<int>((ref) {
  final seen = ref.watch(seenNotificationsProvider);
  return ref.watch(ownerNotificationsProvider).where((n) => !seen.contains(n.key)).length;
});

/// Keys of notifications the owner deleted.
class DeletedNotifications extends Notifier<Set<String>> {
  @override
  Set<String> build() => ref.watch(_notificationStateProvider).value?.deleted ?? const {};

  void delete(Iterable<String> keys) {
    final uid = ref.read(authStateProvider).value;
    final fresh = [for (final k in keys) if (!state.contains(k)) k];
    if (uid == null || fresh.isEmpty) return;
    state = {...state, ...fresh};
    ref.read(userRepositoryProvider).deleteNotifications(uid, fresh);
  }
}

final deletedNotificationsProvider =
    NotifierProvider<DeletedNotifications, Set<String>>(DeletedNotifications.new);
