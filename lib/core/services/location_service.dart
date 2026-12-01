import 'package:location/location.dart' as loc;

/// 📍 Location Service
/// Gets the device's current GPS location (with permissions) to
/// calculate real distances to destinations, as in the
/// "Nearby" section of the prototype.
class LocationService {
  static final LocationService instance = LocationService._internal();
  LocationService._internal();

  final loc.Location _location = loc.Location();

  /// Guadalajara center — used as a fallback if the user denies
  /// the location permission or GPS is unavailable, so the
  /// app stays usable (it never breaks the screen, just isn't exact).
  static const double fallbackLat = 20.6767;
  static const double fallbackLng = -103.3475;

  /// true si la app ya tiene permiso de ubicación (para mostrar el punto
  /// azul del usuario en el mapa).
  Future<bool> isPermissionGranted() async {
    try {
      final p = await _location.hasPermission();
      return p == loc.PermissionStatus.granted ||
          p == loc.PermissionStatus.grantedLimited;
    } catch (_) {
      return false;
    }
  }

  /// Returns the device's real (lat, lng), or the Guadalajara-center
  /// fallback if a real location can't be obtained.
  Future<(double, double)> getCurrentLatLng() async {
    try {
      var serviceEnabled = await _location.serviceEnabled();
      if (!serviceEnabled) {
        serviceEnabled = await _location
            .requestService()
            .timeout(const Duration(seconds: 15));
        if (!serviceEnabled) return (fallbackLat, fallbackLng);
      }

      var permission = await _location.hasPermission();
      if (permission == loc.PermissionStatus.denied) {
        permission = await _location
            .requestPermission()
            .timeout(const Duration(seconds: 30));
        if (permission != loc.PermissionStatus.granted &&
            permission != loc.PermissionStatus.grantedLimited) {
          return (fallbackLat, fallbackLng);
        }
      }
      if (permission == loc.PermissionStatus.deniedForever) {
        return (fallbackLat, fallbackLng);
      }

      final data = await _location
          .getLocation()
          .timeout(const Duration(seconds: 8));
      if (data.latitude == null || data.longitude == null) {
        return (fallbackLat, fallbackLng);
      }
      return (data.latitude!, data.longitude!);
    } catch (_) {
      // GPS apagado, permiso negado, emulador sin sensores, etc.
      // The app keeps working with the Guadalajara-center fallback.
      return (fallbackLat, fallbackLng);
    }
  }
}
