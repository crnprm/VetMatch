import '../../core/date_format.dart';
import '../../data/models/pet.dart';
import '../../domain/eligibility.dart';
import '../pets/pet_labels.dart';

String _age(int months) =>
    months % 12 == 0 ? '${months ~/ 12} yaşında' : '$months aylık';

/// One reason [pet] cannot be matched, as shown to its owner (the matching
/// screen and the assistant use the same wording).
String eligibilityProblemText(Pet pet, EligibilityProblem p) => switch (p) {
  NoBreedRule() when pet.breed == 'mixed' =>
    'Melez hayvanlar eşleştirmeye kapalı',
  NoBreedRule() when noChipSpecies.contains(pet.species) =>
    '${breedLabel(pet.breed)} eşleştirmeye kapalı',
  NoBreedRule() => 'Bu ırk için eşleştirme kuralı yok',
  Neutered() => 'Kısırlaştırılmış',
  TooYoung(:final minAgeMonths) =>
    'Eşleşme için en az ${_age(minAgeMonths)} olmalı',
  TooOld(:final maxAgeMonths) =>
    'Eşleşme için en fazla ${_age(maxAgeMonths)} olmalı',
  MissingTest(:final testType) => 'Eksik test: ${testLabel(testType)}',
  PendingTest(:final testType) =>
    'Veteriner onayı bekleniyor: ${testLabel(testType)}',
  ExpiredTest(:final testType, :final validUntil) =>
    'Süresi dolmuş test: ${testLabel(testType)} (${formatDate(validUntil)})',
};
