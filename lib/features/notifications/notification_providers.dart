import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/health_record.dart';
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

/// Keys of notifications already seen. Kept only while the app runs; a
/// stored "last seen" field would need a change in the data layer.
class SeenNotifications extends Notifier<Set<String>> {
  @override
  Set<String> build() {
    // A different account starts with nothing seen.
    ref.watch(authStateProvider);
    return const {};
  }

  void markSeen(Iterable<String> keys) => state = {...state, ...keys};
}

final seenNotificationsProvider =
    NotifierProvider<SeenNotifications, Set<String>>(SeenNotifications.new);

final unreadNotificationCountProvider = Provider<int>((ref) {
  final seen = ref.watch(seenNotificationsProvider);
  return ref.watch(ownerNotificationsProvider).where((n) => !seen.contains(n.key)).length;
});

/// Keys of notifications the owner deleted. Like [SeenNotifications], kept
/// only while the app runs.
class DeletedNotifications extends Notifier<Set<String>> {
  @override
  Set<String> build() {
    ref.watch(authStateProvider);
    return const {};
  }

  void delete(Iterable<String> keys) => state = {...state, ...keys};
}

final deletedNotificationsProvider =
    NotifierProvider<DeletedNotifications, Set<String>>(DeletedNotifications.new);
