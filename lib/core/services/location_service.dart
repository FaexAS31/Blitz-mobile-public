import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

/// Service for handling device location.
class LocationService {
  /// Check if location services are enabled and permissions granted.
  Future<bool> isLocationAvailable() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return false;

      final permission = await Geolocator.checkPermission();
      return permission == LocationPermission.always ||
          permission == LocationPermission.whileInUse;
    } catch (e) {
      debugPrint('Location availability check failed: $e');
      return false;
    }
  }

  /// Request location permission.
  /// Returns true if permission granted.
  Future<bool> requestPermission() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        // Location services are disabled
        return false;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          return false;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        // Permissions are permanently denied
        return false;
      }

      return true;
    } catch (e) {
      debugPrint('Location permission request failed: $e');
      return false;
    }
  }

  /// Get current position.
  /// Returns null if location unavailable.
  Future<Position?> getCurrentPosition() async {
    try {
      final hasPermission = await requestPermission();
      if (!hasPermission) return null;

      try {
        return await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.medium,
            timeLimit: Duration(seconds: 10),
          ),
        );
      } catch (e) {
        // Fresh fix timed out — fall back to last known position so heat map
        // still gets a coordinate instead of dropping the blitz_start log.
        debugPrint('getCurrentPosition timed out, trying last known: $e');
        return await Geolocator.getLastKnownPosition();
      }
    } catch (e) {
      debugPrint('Failed to get current position: $e');
      return null;
    }
  }

  /// Get current position as a map suitable for API.
  /// Returns null if location unavailable.
  Future<Map<String, double>?> getCurrentLocationMap() async {
    final position = await getCurrentPosition();
    if (position == null) return null;

    return {
      'lat': position.latitude,
      'lng': position.longitude,
    };
  }
}
