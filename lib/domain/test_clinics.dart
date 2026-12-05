import '../data/models/clinic.dart';
import '../data/models/species.dart';

/// The clinic capability a health test needs. A test missing here (such as
/// the PKD1 DNA swab) can be done at any clinic that treats the species.
const testCapabilities = {
  'hcm_echo': 'echocardiography',
  'hip_elbow': 'xray',
  'eye_exam': 'eye_exam',
  'dental_exam': 'exotic',
};

/// Whether [clinic] can do [testType] for a pet of [species].
bool canDoTest(Clinic clinic, Species species, String testType) {
  final capability = testCapabilities[testType];
  return clinic.species.contains(species) &&
      (capability == null || clinic.capabilities.contains(capability));
}
