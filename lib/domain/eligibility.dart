import '../data/models/breed_rule.dart';
import '../data/models/health_record.dart';
import '../data/models/match_request.dart';
import '../data/models/pet.dart';

/// Whole months since [birthDate]; a month counts once the same day is reached.
int ageInMonths(DateTime birthDate, DateTime now) {
  var months = (now.year - birthDate.year) * 12 + now.month - birthDate.month;
  if (now.day < birthDate.day) months--;
  return months;
}

/// Why a pet cannot be matched; shown to its owner on the matching screen.
sealed class EligibilityProblem {
  const EligibilityProblem();
}

/// The breed has no rule (e.g. mixed), so it is never matched.
class NoBreedRule extends EligibilityProblem {
  const NoBreedRule();
  @override
  bool operator ==(Object other) => other is NoBreedRule;
  @override
  int get hashCode => 0;
}

class Neutered extends EligibilityProblem {
  const Neutered();
  @override
  bool operator ==(Object other) => other is Neutered;
  @override
  int get hashCode => 1;
}

class TooYoung extends EligibilityProblem {
  const TooYoung(this.minAgeMonths);
  final int minAgeMonths;
  @override
  bool operator ==(Object other) => other is TooYoung && other.minAgeMonths == minAgeMonths;
  @override
  int get hashCode => Object.hash(2, minAgeMonths);
}

class TooOld extends EligibilityProblem {
  const TooOld(this.maxAgeMonths);
  final int maxAgeMonths;
  @override
  bool operator ==(Object other) => other is TooOld && other.maxAgeMonths == maxAgeMonths;
  @override
  int get hashCode => Object.hash(3, maxAgeMonths);
}

/// No approved, pending or expired record of the test.
class MissingTest extends EligibilityProblem {
  const MissingTest(this.testType);
  final String testType;
  @override
  bool operator ==(Object other) => other is MissingTest && other.testType == testType;
  @override
  int get hashCode => Object.hash(4, testType);
}

/// Sent to a vet, not decided yet.
class PendingTest extends EligibilityProblem {
  const PendingTest(this.testType);
  final String testType;
  @override
  bool operator ==(Object other) => other is PendingTest && other.testType == testType;
  @override
  int get hashCode => Object.hash(5, testType);
}

/// Approved once, but [validUntil] has passed.
class ExpiredTest extends EligibilityProblem {
  const ExpiredTest(this.testType, this.validUntil);
  final String testType;
  final DateTime validUntil;
  @override
  bool operator ==(Object other) =>
      other is ExpiredTest && other.testType == testType && other.validUntil == validUntil;
  @override
  int get hashCode => Object.hash(6, testType, validUntil);
}

/// Everything that keeps an active [pet] from being matched; empty when it
/// is eligible (PLAN.md, "Uygunluk").
List<EligibilityProblem> eligibilityProblems({
  required Pet pet,
  required BreedRule? rule,
  required Iterable<HealthRecord> records,
  required DateTime now,
}) {
  final problems = <EligibilityProblem>[
    if (rule == null) const NoBreedRule(),
    if (pet.neutered) const Neutered(),
  ];
  if (rule == null) return problems;
  final age = ageInMonths(pet.birthDate, now);
  if (age < rule.minAgeMonths) problems.add(TooYoung(rule.minAgeMonths));
  if (age > rule.maxAgeMonths) problems.add(TooOld(rule.maxAgeMonths));
  for (final t in rule.requiredTests) {
    final mine = [for (final r in records) if (r.petId == pet.id && r.testType == t.testType) r];
    final approved = [for (final r in mine) if (r.status == HealthStatus.approved && r.validUntil != null) r];
    if (approved.any((r) => r.validUntil!.isAfter(now))) continue;
    if (mine.any((r) => r.status == HealthStatus.pending)) {
      problems.add(PendingTest(t.testType));
    } else if (approved.isNotEmpty) {
      final last = approved.map((r) => r.validUntil!).reduce((a, b) => a.isAfter(b) ? a : b);
      problems.add(ExpiredTest(t.testType, last));
    } else {
      problems.add(MissingTest(t.testType));
    }
  }
  return problems;
}

/// Active and without any [eligibilityProblems].
bool isEligible({
  required Pet pet,
  required BreedRule? rule,
  required Iterable<HealthRecord> records,
  required DateTime now,
}) =>
    pet.active && eligibilityProblems(pet: pet, rule: rule, records: records, now: now).isEmpty;

/// Pets [mine] can be matched with, out of [pool] (active pets of the same
/// breed): eligible, opposite sex, another owner who is not blocked. Empty
/// while [mine] itself is not eligible.
List<Pet> candidatesFor({
  required Pet mine,
  required Iterable<Pet> pool,
  required Map<String, BreedRule> rules,
  required Iterable<HealthRecord> records,
  required Set<String> blockedOwnerIds,
  required DateTime now,
}) {
  final rule = rules[mine.breed];
  bool eligible(Pet p) => isEligible(pet: p, rule: rule, records: records, now: now);
  if (!eligible(mine)) return const [];
  return [
    for (final p in pool)
      if (p.ownerId != mine.ownerId &&
          p.breed == mine.breed &&
          p.sex != mine.sex &&
          !blockedOwnerIds.contains(p.ownerId) &&
          eligible(p))
        p,
  ];
}

enum PairStatus { none, iSent, theySent, matched }

/// Where my pet [myPetId] and [otherPetId] stand, from the requests I can see
/// (incoming and outgoing together).
PairStatus pairStatus(String myPetId, String otherPetId, Iterable<MatchRequest> requests) {
  final mine = MatchRequest.idFor(myPetId, otherPetId);
  final theirs = MatchRequest.idFor(otherPetId, myPetId);
  final between = [for (final r in requests) if (r.id == mine || r.id == theirs) r];
  if (between.any((r) => r.status == MatchStatus.accepted)) return PairStatus.matched;
  if (between.any((r) => r.id == theirs && r.status == MatchStatus.pending)) return PairStatus.theySent;
  if (between.any((r) => r.id == mine && r.status == MatchStatus.pending)) return PairStatus.iSent;
  return PairStatus.none;
}
