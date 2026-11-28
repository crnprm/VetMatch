import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:vetmatch/core/distance.dart';
import 'package:vetmatch/data/models/clinic.dart';
import 'package:vetmatch/data/models/species.dart';

Clinic _clinic(String id, LatLng at) => Clinic(
      id: id,
      name: id,
      location: at,
      species: const [Species.cat],
      capabilities: const [],
      address: '',
      phone: '',
      workingHours: const [],
      googleRating: 0,
    );

void main() {
  group('formatDistance', () {
    test('under a kilometre shows metres rounded to 10', () {
      expect(formatDistance(0), '0 m');
      expect(formatDistance(847), '850 m');
    });

    test('rounding up to 1000 m switches to kilometres', () {
      expect(formatDistance(996), '1,0 km');
    });

    test('under 10 km shows one decimal with a comma', () {
      expect(formatDistance(1234), '1,2 km');
      expect(formatDistance(9940), '9,9 km');
    });

    test('10 km and above shows whole kilometres', () {
      expect(formatDistance(9960), '10 km');
      expect(formatDistance(612400), '612 km');
    });
  });

  test('clinicsByDistance puts the nearest first', () {
    const me = LatLng(38.35, 38.31);
    final far = _clinic('far', const LatLng(38.50, 38.31));
    final near = _clinic('near', const LatLng(38.351, 38.31));
    final mid = _clinic('mid', const LatLng(38.40, 38.31));

    final sorted = clinicsByDistance([far, near, mid], me);

    expect([for (final c in sorted) c.clinic.id], ['near', 'mid', 'far']);
    expect(sorted.first.meters, closeTo(111, 2));
  });

  test('clinicsByDistance on an empty list is empty', () {
    expect(clinicsByDistance([], const LatLng(0, 0)), isEmpty);
  });
}
