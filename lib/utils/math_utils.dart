import 'dart:math' as Math;

class DistanceCalculator {
  static const double earthRadiusKm = 6371;

  /// Calculate distance between two coordinates using Haversine formula
  /// Returns distance in kilometers
  static double calculateDistance({
    required double lat1,
    required double lng1,
    required double lat2,
    required double lng2,
  }) {
    final dLat = degreesToRadians(lat2 - lat1);
    final dLng = degreesToRadians(lng2 - lng1);

    final a = (Math.sin(dLat / 2) * Math.sin(dLat / 2)) +
        (Math.cos(degreesToRadians(lat1)) *
            Math.cos(degreesToRadians(lat2)) *
            Math.sin(dLng / 2) *
            Math.sin(dLng / 2));

    final c = 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
    final distance = earthRadiusKm * c;

    return distance;
  }

  /// Convert degrees to radians
  static double degreesToRadians(double degrees) {
    return degrees * (Math.pi / 180);
  }

  /// Calculate shipping cost based on distance
  static double calculateShippingCost(double distance) {
    const double baseRate = 10000;
    const double perKmRate = 2000;
    const double freeShippingKm = 10;

    if (distance <= freeShippingKm) {
      return baseRate;
    }

    final extraKm = distance - freeShippingKm;
    return baseRate + (perKmRate * extraKm);
  }
}
