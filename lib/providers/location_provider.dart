import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

/// Demo clinics are in Malatya; used when the real location is unavailable.
const malatyaCenter = LatLng(38.3552, 38.3095);

/// [isFallback] is true when [point] is [malatyaCenter] instead of the device.
typedef UserPosition = ({LatLng point, bool isFallback});

final userPositionProvider = FutureProvider<UserPosition>((ref) async {
  const fallback = (point: malatyaCenter, isFallback: true);
  try {
    if (!await Geolocator.isLocationServiceEnabled()) return fallback;
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      return fallback;
    }
    final p = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.medium,
        timeLimit: Duration(seconds: 10),
      ),
    );
    return (point: LatLng(p.latitude, p.longitude), isFallback: false);
  } catch (_) {
    return fallback;
  }
});
