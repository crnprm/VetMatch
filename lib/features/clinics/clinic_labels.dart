import '../../data/models/species.dart';

const speciesLabels = {
  Species.cat: 'Kedi',
  Species.dog: 'Köpek',
  Species.rabbit: 'Tavşan',
  Species.bird: 'Kuş',
  Species.fish: 'Balık',
};

const _capabilityLabels = {
  'echocardiography': 'Ekokardiyografi',
  'ultrasound': 'Ultrason',
  'xray': 'Röntgen',
  'surgery': 'Cerrahi',
  'emergency_24h': '7/24 acil',
  'eye_exam': 'Göz muayenesi',
  'exotic': 'Egzotik hayvan muayenesi',
};

/// Known capability keys in display order (the home page filter chips).
Iterable<String> get capabilityKeys => _capabilityLabels.keys;

/// Unknown keys are shown as they are rather than hidden.
String capabilityLabel(String key) => _capabilityLabels[key] ?? key;

/// "4,7"
String formatRating(double rating) =>
    rating.toStringAsFixed(1).replaceAll('.', ',');
