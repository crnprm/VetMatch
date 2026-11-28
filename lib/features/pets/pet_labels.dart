import '../../data/models/pet.dart';
import '../../data/models/species.dart';

const _breedLabels = {
  'sphynx': 'Sfenks',
  'golden_retriever': 'Golden Retriever',
  'mixed': 'Melez',
};

String breedLabel(String key) => _breedLabels[key] ?? key;

/// Breeds offered when adding a pet; the first ones have breed rules.
const breedsBySpecies = {
  Species.cat: ['sphynx', 'mixed'],
  Species.dog: ['golden_retriever', 'mixed'],
};

const sexLabels = {Sex.female: 'Dişi', Sex.male: 'Erkek'};

const _testLabels = {
  'hcm_echo': 'HCM taraması (ekokardiyografi)',
  'hip_elbow': 'Kalça ve dirsek skorlaması',
  'eye_exam': 'Göz muayenesi',
};

String testLabel(String key) => _testLabels[key] ?? key;
