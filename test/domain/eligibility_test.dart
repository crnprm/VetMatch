import 'package:flutter_test/flutter_test.dart';
import 'package:vetmatch/data/models/breed_rule.dart';
import 'package:vetmatch/data/models/health_record.dart';
import 'package:vetmatch/data/models/match_request.dart';
import 'package:vetmatch/data/models/pet.dart';
import 'package:vetmatch/data/models/species.dart';
import 'package:vetmatch/domain/eligibility.dart';

void main() {
  final now = DateTime(2026, 11, 29);
  const rule = BreedRule(
    id: 'sphynx',
    species: Species.cat,
    breed: 'Sfenks',
    requiredTests: [RequiredTest(testType: 'hcm_echo', validityMonths: 12)],
    minAgeMonths: 12,
    maxAgeMonths: 84,
  );
  final rules = {'sphynx': rule};

  Pet pet(String id, {String owner = 'u1', Sex sex = Sex.female, DateTime? born,
          bool neutered = false, bool active = true, String breed = 'sphynx'}) =>
      Pet(
        id: id,
        ownerId: owner,
        name: id,
        species: Species.cat,
        breed: breed,
        sex: sex,
        birthDate: born ?? DateTime(2024, 1, 1),
        neutered: neutered,
        chipNo: '900000000000000',
        active: active,
      );

  HealthRecord approved(String petId, {DateTime? validUntil, HealthStatus status = HealthStatus.approved}) =>
      HealthRecord(
        id: 'r-$petId',
        petId: petId,
        ownerId: 'x',
        testType: 'hcm_echo',
        vetId: 'v',
        clinicId: 'c',
        status: status,
        createdAt: DateTime(2026, 6, 1),
        approvedAt: DateTime(2026, 6, 2),
        validUntil: validUntil ?? DateTime(2027, 6, 2),
      );

  group('ageInMonths', () {
    test('a month counts once the same day is reached', () {
      expect(ageInMonths(DateTime(2025, 11, 30), now), 11);
      expect(ageInMonths(DateTime(2025, 11, 29), now), 12);
    });
  });

  group('isEligible', () {
    bool eligible(Pet p, List<HealthRecord> records) =>
        isEligible(pet: p, rule: rule, records: records, now: now);

    test('active, not neutered, right age and a valid approved test', () {
      expect(eligible(pet('a'), [approved('a')]), isTrue);
    });

    test('no rule for the breed means not eligible', () {
      expect(isEligible(pet: pet('a', breed: 'mixed'), rule: null, records: [approved('a')], now: now),
          isFalse);
    });

    test('inactive or neutered pets are not eligible', () {
      expect(eligible(pet('a', active: false), [approved('a')]), isFalse);
      expect(eligible(pet('a', neutered: true), [approved('a')]), isFalse);
    });

    test('too young or too old', () {
      expect(eligible(pet('a', born: DateTime(2026, 1, 1)), [approved('a')]), isFalse);
      expect(eligible(pet('a', born: DateTime(2018, 1, 1)), [approved('a')]), isFalse);
    });

    test('the test must be approved, not expired, and for this pet', () {
      expect(eligible(pet('a'), []), isFalse);
      expect(eligible(pet('a'), [approved('a', status: HealthStatus.pending)]), isFalse);
      expect(eligible(pet('a'), [approved('a', validUntil: DateTime(2026, 11, 1))]), isFalse);
      expect(eligible(pet('a'), [approved('b')]), isFalse);
    });
  });

  group('eligibilityProblems', () {
    List<EligibilityProblem> problems(Pet p, List<HealthRecord> records, {BreedRule? r = rule}) =>
        eligibilityProblems(pet: p, rule: r, records: records, now: now);

    test('none for an eligible pet', () {
      expect(problems(pet('a'), [approved('a')]), isEmpty);
    });

    test('a breed without a rule', () {
      expect(problems(pet('a', breed: 'mixed'), [], r: null), [const NoBreedRule()]);
    });

    test('neutered, age and the test, all listed together', () {
      expect(problems(pet('a', neutered: true, born: DateTime(2026, 6, 1)), []), [
        const Neutered(),
        const TooYoung(12),
        const MissingTest('hcm_echo'),
      ]);
      expect(problems(pet('a', born: DateTime(2018, 1, 1)), [approved('a')]), [const TooOld(84)]);
    });

    test('a test waiting for approval or expired', () {
      expect(problems(pet('a'), [approved('a', status: HealthStatus.pending)]),
          [const PendingTest('hcm_echo')]);
      final until = DateTime(2026, 11, 1);
      expect(problems(pet('a'), [approved('a', validUntil: until)]), [ExpiredTest('hcm_echo', until)]);
    });

    test('a valid record wins over an expired one of the same test', () {
      expect(problems(pet('a'), [approved('a', validUntil: DateTime(2026, 1, 1)), approved('a')]), isEmpty);
    });
  });

  group('candidatesFor', () {
    final mine = pet('mine');
    final records = [approved('mine'), approved('male'), approved('female2'), approved('mine2'), approved('blockedPet')];
    final pool = [
      mine,
      pet('male', owner: 'u2', sex: Sex.male),
      pet('female2', owner: 'u3'),
      pet('mine2', sex: Sex.male),
      pet('blockedPet', owner: 'u4', sex: Sex.male),
      pet('noTest', owner: 'u5', sex: Sex.male),
    ];

    List<String> ids({Pet? of, List<HealthRecord>? recs}) => [
          for (final p in candidatesFor(
            mine: of ?? mine,
            pool: pool,
            rules: rules,
            records: recs ?? records,
            blockedOwnerIds: {'u4'},
            now: now,
          ))
            p.id,
        ];

    test('eligible pets of the opposite sex, from other owners, not blocked', () {
      expect(ids(), ['male']);
    });

    test('nothing while my own pet is not eligible', () {
      expect(ids(recs: [approved('male')]), isEmpty);
    });
  });

  group('pairStatus', () {
    MatchRequest req(String from, String to, MatchStatus status) => MatchRequest(
          fromPetId: from,
          toPetId: to,
          fromOwnerId: 'a',
          toOwnerId: 'b',
          status: status,
          createdAt: now,
          resendAllowed: false,
          sendCount: 1,
          windowStart: now,
        );

    test('no open request', () {
      expect(pairStatus('m', 'o', [req('o', 'm', MatchStatus.rejected)]), PairStatus.none);
    });

    test('they sent, I sent, or matched', () {
      expect(pairStatus('m', 'o', [req('o', 'm', MatchStatus.pending)]), PairStatus.theySent);
      expect(pairStatus('m', 'o', [req('m', 'o', MatchStatus.pending)]), PairStatus.iSent);
      expect(pairStatus('m', 'o', [req('m', 'o', MatchStatus.accepted)]), PairStatus.matched);
      expect(pairStatus('m', 'o', [req('o', 'm', MatchStatus.accepted)]), PairStatus.matched);
    });

    test('a match wins over a pending request the other way', () {
      expect(
        pairStatus('m', 'o', [req('o', 'm', MatchStatus.pending), req('m', 'o', MatchStatus.accepted)]),
        PairStatus.matched,
      );
    });
  });
}
