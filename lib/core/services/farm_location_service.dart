import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';

class FarmLocationService {
  Future<String> locate() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw StateError(
        'Turn on location services or enter your farm location manually.',
      );
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      throw StateError(
        'Location permission was not granted. Enter your farm location manually.',
      );
    }
    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.medium,
        timeLimit: Duration(seconds: 15),
      ),
    );
    try {
      final places = await Geocoding()
          .placemarkFromCoordinates(position.latitude, position.longitude)
          .timeout(const Duration(seconds: 10));
      if (places.isNotEmpty) {
        final p = places.first;
        final parts = [
          p.subLocality,
          p.locality,
          p.administrativeArea,
          p.country,
        ].whereType<String>().where((s) => s.trim().isNotEmpty).toSet();
        if (parts.isNotEmpty) return parts.join(', ');
      }
    } catch (_) {
      /* Coordinates stay editable if reverse geocoding is unavailable. */
    }
    return '${position.latitude.toStringAsFixed(5)}, ${position.longitude.toStringAsFixed(5)}';
  }
}
