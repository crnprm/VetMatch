import '../../data/models/pet.dart';
import '../../data/models/species.dart';

const _breedLabels = {
  'sphynx': 'Sfenks',
  'british_shorthair': 'British Shorthair',
  'golden_retriever': 'Golden Retriever',
  'holland_lop': 'Hollanda Lop',
  'budgerigar': 'Muhabbet kuşu',
  'clownfish': 'Palyaço balığı',
  'mixed': 'Melez',
};

String breedLabel(String key) => _breedLabels[key] ?? key;

/// Breeds offered when adding a pet. Those with a breed rule can be matched;
/// mixed breeds, budgies and clownfish cannot (PLAN.md, "Irklar").
const breedsBySpecies = {
  Species.cat: ['sphynx', 'british_shorthair', 'mixed'],
  Species.dog: ['golden_retriever', 'mixed'],
  Species.rabbit: ['holland_lop', 'mixed'],
  Species.bird: ['budgerigar'],
  Species.fish: ['clownfish'],
};

/// Not asked for a microchip or neutering: birds wear leg rings, fish
/// carry nothing, and neither is ever matched.
const noChipSpecies = {Species.bird, Species.fish};

const sexLabels = {Sex.female: 'Dişi', Sex.male: 'Erkek'};

const _testLabels = {
  'hcm_echo': 'HCM taraması (ekokardiyografi)',
  'pkd_dna': 'PKD1 DNA testi (böbrek)',
  'dental_exam': 'Diş ve çene muayenesi',
  'hip_elbow': 'Kalça ve dirsek skorlaması',
  'eye_exam': 'Göz muayenesi',
};

String testLabel(String key) => _testLabels[key] ?? key;
