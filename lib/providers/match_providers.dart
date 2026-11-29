import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/contact.dart';
import '../data/models/health_record.dart';
import '../data/models/match_request.dart';
import '../data/models/pet.dart';
import '../domain/eligibility.dart';
import 'pet_providers.dart';
import 'profile_providers.dart';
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
final contactProvider = FutureProvider.autoDispose.family<Contact?, String>((ref, uid) {
  // Read again when the other side accepts while this screen is open.
  bool matched(AsyncValue<List<MatchRequest>> requests) =>
      requests.value?.any((r) =>
          r.status == MatchStatus.accepted && (r.fromOwnerId == uid || r.toOwnerId == uid)) ??
      false;
  ref.watch(incomingRequestsProvider.select(matched));
  ref.watch(outgoingRequestsProvider.select(matched));
  return ref.watch(userRepositoryProvider).getContact(uid);
});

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

/// Why my pet [petId] cannot be matched: empty when it is eligible, null
/// while the data is still loading.
final myPetProblemsProvider = Provider.family<List<EligibilityProblem>?, String>((ref, petId) {
  final mine = ref.watch(myPetsProvider).value?.where((p) => p.id == petId).firstOrNull;
  final rules = ref.watch(breedRulesProvider).value;
  final records = ref.watch(petRecordsProvider(petId)).value;
  if (mine == null || rules == null || records == null) return null;
  return eligibilityProblems(pet: mine, rule: rules[mine.breed], records: records, now: DateTime.now());
});

/// Active pets of a breed, mine included.
final _breedPoolProvider = StreamProvider.family<List<Pet>, String>(
  (ref, breed) => ref.watch(petRepositoryProvider).watchActivePetsOfBreed(breed),
);

/// Health records of every pet in a breed's pool.
final _poolRecordsProvider = StreamProvider.family<List<HealthRecord>, String>((ref, breed) {
  final ids = [for (final p in ref.watch(_breedPoolProvider(breed)).value ?? const <Pet>[]) p.id];
  return ref.watch(healthRepositoryProvider).watchRecordsOfPets(ids);
});

/// Pets [myPetId] can be matched with (lib/domain/eligibility.dart), minus
/// the skipped ones.
final candidatesProvider = Provider.family<List<Pet>, String>((ref, myPetId) {
  final mine = ref.watch(myPetsProvider).value?.where((p) => p.id == myPetId).firstOrNull;
  if (mine == null) return const [];
  final skipped = ref.watch(skippedCandidatesProvider);
  return [
    for (final p in candidatesFor(
      mine: mine,
      pool: ref.watch(_breedPoolProvider(mine.breed)).value ?? const [],
      rules: ref.watch(breedRulesProvider).value ?? const {},
      records: ref.watch(_poolRecordsProvider(mine.breed)).value ?? const [],
      blockedOwnerIds: ref.watch(blockedIdsProvider).value ?? const {},
      now: DateTime.now(),
    ))
      if (!skipped.contains(MatchRequest.idFor(myPetId, p.id))) p,
  ];
});
