import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';

class LocationService {
  /// Calculate straight-line distance in metres between two coordinates.
  double calculateDistance(
    double startLat,
    double startLng,
    double endLat,
    double endLng,
  ) {
    return Geolocator.distanceBetween(startLat, startLng, endLat, endLng);
  }

  /// Returns true if the user is within [radius] metres of the target point.
  bool isWithinRadius(
    double startLat,
    double startLng,
    double endLat,
    double endLng,
    double radius,
  ) {
    final distance = calculateDistance(startLat, startLng, endLat, endLng);
    return distance <= radius;
  }

  /// Request and validate location permissions.
  Future<void> _checkPermission() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw Exception("Location services are disabled.");
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      throw Exception("Location permission denied.");
    }
    if (permission == LocationPermission.deniedForever) {
      throw Exception("Location permissions are permanently denied.");
    }
  }

  /// Returns the current GPS [Position] of the device.
  Future<Position> getCurrentLocation() async {
    await _checkPermission();
    return await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
      ),
    );
  }

  /// Converts a [Position] into a human-readable address string.
  Future<String> getAddressFromCoordinates(Position position) async {
    try {
      if (position.latitude == 0 && position.longitude == 0) {
        return "Invalid coordinates";
      }
      List<Placemark> placemarks = await placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );
      if (placemarks.isEmpty) return "Unknown location";

      final place = placemarks.first;
      return [
        place.name,
        place.locality,
        place.administrativeArea,
        place.country,
      ].where((e) => e != null && e.isNotEmpty).join(", ");
    } catch (e) {
      return "Address unavailable";
    }
  }
}