import 'package:latlong2/latlong.dart';

import '../data/models/clinic.dart';

const _distance = Distance();

/// "850 m", "1,2 km", "12 km".
String formatDistance(double meters) {
  final roundedMeters = (meters / 10).round() * 10;
  if (roundedMeters < 1000) return '$roundedMeters m';
  final km = meters / 1000;
  if (km < 9.95) return '${km.toStringAsFixed(1).replaceAll('.', ',')} km';
  return '${km.round()} km';
}

/// [clinics] with their distance from [from] in metres, nearest first.
List<({Clinic clinic, double meters})> clinicsByDistance(
  List<Clinic> clinics,
  LatLng from,
) {
  return [
    for (final c in clinics) (clinic: c, meters: _distance(from, c.location)),
  ]..sort((a, b) => a.meters.compareTo(b.meters));
}
