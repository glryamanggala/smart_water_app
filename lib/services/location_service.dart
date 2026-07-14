import 'package:geolocator/geolocator.dart';
import 'dart:math' as math;

class LocationService {
  // Koordinat Stasiun Air (Manado)
  static const double STATION_LATITUDE = -0.5500;
  static const double STATION_LONGITUDE = 120.8250;

  // Tarif Ongkir
  static const double BASE_SHIPPING_COST = 10000;
  static const double ADDITIONAL_COST_PER_KM = 2000;

  /// Request location permission
  Future<LocationPermission> requestPermission() async {
    return await Geolocator.requestPermission();
  }

  /// ✅ CHECK IF LOCATION SERVICE IS ENABLED (ADDED)
  Future<bool> isLocationServiceEnabled() async {
    return await Geolocator.isLocationServiceEnabled();
  }

  /// Get current location using proper Geolocator API
  Future<Position?> getCurrentLocation() async {
    try {
      // ✅ Check if location service enabled
      final isServiceEnabled = await isLocationServiceEnabled();
      if (!isServiceEnabled) {
        print('❌ Location services are disabled.');
        return null;
      }

      // ✅ Check permission
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        print('❌ Location permissions are denied');
        return null;
      }

      // ✅ Get position using proper API (Geolocator v11)
      final position = await Geolocator.getCurrentPosition(
        timeLimit: const Duration(seconds: 10),
      );

      return position;
    } catch (e) {
      print('❌ Error getting location: $e');
      return null;
    }
  }

  /// Calculate distance between two coordinates (in KM)
  /// Using Haversine formula
  double calculateDistance(double lat1, double lon1, double lat2, double lon2) {
    const double radiusEarth = 6371; // Radius bumi dalam km
    final double dLat = _toRad(lat2 - lat1);
    final double dLon = _toRad(lon2 - lon1);
    final double a = (math.sin(dLat / 2) * math.sin(dLat / 2)) +
        (math.cos(_toRad(lat1)) *
            math.cos(_toRad(lat2)) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2));
    final double c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return radiusEarth * c;
  }

  double _toRad(double degree) {
    return degree * (math.pi / 180);
  }

  /// Calculate shipping cost based on distance
  /// Formula:
  /// - <= 10 km: Rp 10.000
  /// - > 10 km: Rp 10.000 + (Rp 2.000 × km di atas 10)
  double calculateShippingCost(double distanceInKm) {
    if (distanceInKm <= 10) {
      return BASE_SHIPPING_COST;
    } else {
      final double excessKm = distanceInKm - 10;
      return BASE_SHIPPING_COST + (excessKm * ADDITIONAL_COST_PER_KM);
    }
  }

  /// Get distance from station to location
  double getDistanceFromStation(double customerLat, double customerLon) {
    return calculateDistance(
      STATION_LATITUDE,
      STATION_LONGITUDE,
      customerLat,
      customerLon,
    );
  }

  /// Get shipping cost from station to location
  double getShippingCostFromStation(double customerLat, double customerLon) {
    final distance = getDistanceFromStation(customerLat, customerLon);
    return calculateShippingCost(distance);
  }

  /// Get last known position (faster, but less accurate)
  Future<Position?> getLastKnownPosition() async {
    try {
      final position = await Geolocator.getLastKnownPosition();
      return position;
    } catch (e) {
      print('❌ Error getting last known position: $e');
      return null;
    }
  }

  /// Open location settings
  Future<bool> openLocationSettings() async {
    return await Geolocator.openLocationSettings();
  }

  /// Open app settings
  Future<bool> openAppSettings() async {
    return await Geolocator.openAppSettings();
  }
}
