import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/contact.dart';
import '../data/models/match_request.dart';
import '../data/models/pet.dart';
import 'repository_providers.dart';

/// Uids the signed-in user's spam box holds (PLAN.md, spam rules).
final spamSenderIdsProvider = StreamProvider<Set<String>>((ref) {
  final uid = ref.watch(authStateProvider).value;
  if (uid == null) return Stream.value(const {});
  return ref
      .watch(matchRepositoryProvider)
      .watchSpamSenders(uid)
      .map((list) => {for (final s in list) s.senderUid});
});

/// Requests sent to the signed-in user, newest first. Pending requests from
/// spam senders are left out; they belong to the spam box.
final incomingRequestsProvider =
    StreamProvider<List<MatchRequest>>((ref) async* {
  final uid = ref.watch(authStateProvider).value;
  if (uid == null) {
    yield const [];
    return;
  }
  final spam = await ref.watch(spamSenderIdsProvider.future);
  yield* ref.watch(matchRepositoryProvider).watchIncoming(uid).map(
        (list) => [
          for (final r in list)
            if (!(r.status == MatchStatus.pending && spam.contains(r.fromOwnerId))) r,
        ]..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
      );
});

/// Requests the signed-in user sent, newest first.
final outgoingRequestsProvider = StreamProvider<List<MatchRequest>>((ref) {
  final uid = ref.watch(authStateProvider).value;
  if (uid == null) return Stream.value(const []);
  return ref.watch(matchRepositoryProvider).watchOutgoing(uid).map(
        (list) => list.toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
      );
});

/// A user's phone and address, or null while there is no accepted match
/// between you. Not cached, so it is read again after a request is accepted.
final contactProvider = FutureProvider.autoDispose.family<Contact?, String>(
  (ref, uid) => ref.watch(userRepositoryProvider).getContact(uid),
);

/// Candidates passed over with "Geç", as `{myPetId}_{otherPetId}`. Kept only
/// while the app runs; nothing is written to the database.
class SkippedCandidates extends Notifier<Set<String>> {
  @override
  Set<String> build() => const {};

  void skip(String myPetId, String otherPetId) =>
      state = {...state, MatchRequest.idFor(myPetId, otherPetId)};
}

final skippedCandidatesProvider =
    NotifierProvider<SkippedCandidates, Set<String>>(SkippedCandidates.new);

/// Pets [myPetId] can be matched with, minus the skipped ones.
final candidatesProvider = Provider.family<List<Pet>, String>((ref, myPetId) {
  // Phase 3: fill from the eligibility logic in lib/domain (PLAN.md,
  // "Uygunluk"). Empty until then.
  const eligible = <Pet>[];
  final skipped = ref.watch(skippedCandidatesProvider);
  return [
    for (final p in eligible)
      if (!skipped.contains(MatchRequest.idFor(myPetId, p.id))) p,
  ];
});
