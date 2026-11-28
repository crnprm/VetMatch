import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/app_user.dart';
import '../data/models/pet.dart';
import '../data/models/transfer_request.dart';
import 'repository_providers.dart';

/// Pending transfers the signed-in user has been offered, newest first.
final incomingTransfersProvider = StreamProvider<List<TransferRequest>>((ref) {
  final uid = ref.watch(authStateProvider).value;
  if (uid == null) return Stream.value(const []);
  return ref.watch(transferRepositoryProvider).watchIncoming(uid).map(
        (list) => [
          for (final t in list)
            if (t.status == TransferStatus.pending) t,
        ]..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
      );
});

/// The signed-in user's pending outgoing transfers, keyed by pet id.
final outgoingTransfersProvider =
    StreamProvider<Map<String, TransferRequest>>((ref) {
  final uid = ref.watch(authStateProvider).value;
  if (uid == null) return Stream.value(const {});
  return ref.watch(transferRepositoryProvider).watchOutgoing(uid).map(
        (list) => {
          for (final t in list)
            if (t.status == TransferStatus.pending) t.petId: t,
        },
      );
});

/// Another user's profile, e.g. the other side of a transfer.
final userProvider = StreamProvider.family<AppUser?, String>(
  (ref, uid) => ref.watch(userRepositoryProvider).watchUser(uid),
);

/// A pet that may belong to someone else (an incoming transfer).
final petProvider = FutureProvider.family<Pet?, String>(
  (ref, petId) => ref.watch(petRepositoryProvider).getPet(petId),
);
