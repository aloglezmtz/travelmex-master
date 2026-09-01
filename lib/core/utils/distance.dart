import 'dart:math' as math;

/// 📏 Calculates the distance in kilometers between two GPS coordinates
/// using the Haversine formula. Precise enough to show
/// "3.7 km" on a destination card — there's no need for PostGIS or
/// external API calls for this.
double distanceKm({
  required double lat1,
  required double lon1,
  required double lat2,
  required double lon2,
}) {
  const earthRadiusKm = 6371.0;
  final dLat = _degToRad(lat2 - lat1);
  final dLon = _degToRad(lon2 - lon1);

  final a = math.pow(math.sin(dLat / 2), 2) +
      math.cos(_degToRad(lat1)) *
          math.cos(_degToRad(lat2)) *
          math.pow(math.sin(dLon / 2), 2);
  final c = 2 * math.asin(math.sqrt(a));

  return earthRadiusKm * c;
}

double _degToRad(double deg) => deg * (math.pi / 180);

/// Readable format: "850 m" if under 1 km, "3.7 km" otherwise.
String formatDistance(double km) {
  if (km < 1) {
    return '${(km * 1000).round()} m';
  }
  return '${km.toStringAsFixed(1)} km';
}
