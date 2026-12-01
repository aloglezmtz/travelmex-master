import 'package:flutter_test/flutter_test.dart';
import 'package:travelmex/core/utils/distance.dart';

// Valores de referencia calculados aparte con la misma fórmula de Haversine
// (radio terrestre 6371 km) para comprobar la implementación en Dart.
void main() {
  group('distanceKm (Haversine)', () {
    test('la distancia de un punto a sí mismo es 0', () {
      final d = distanceKm(lat1: 20.6771, lon1: -103.34697, lat2: 20.6771, lon2: -103.34697);
      expect(d, closeTo(0.0, 1e-9));
    });

    test('un grado de latitud equivale a unos 111.19 km', () {
      final d = distanceKm(lat1: 20.0, lon1: -103.0, lat2: 21.0, lon2: -103.0);
      expect(d, closeTo(111.19, 0.01));
    });

    test('Catedral a Mercado San Juan de Dios: unos 0.745 km', () {
      final d = distanceKm(
        lat1: 20.6771, lon1: -103.34697,
        lat2: 20.67556, lon2: -103.34000,
      );
      expect(d, closeTo(0.745, 0.005));
    });

    test('Catedral a Estadio Akron: unos 12.06 km', () {
      final d = distanceKm(
        lat1: 20.6771, lon1: -103.34697,
        lat2: 20.68167, lon2: -103.46278,
      );
      expect(d, closeTo(12.06, 0.02));
    });

    test('es simétrica: ida y vuelta dan lo mismo', () {
      final ida = distanceKm(lat1: 20.6771, lon1: -103.34697, lat2: 20.7088, lon2: -103.4119);
      final vuelta = distanceKm(lat1: 20.7088, lon1: -103.4119, lat2: 20.6771, lon2: -103.34697);
      expect(ida, closeTo(vuelta, 1e-9));
      expect(ida, closeTo(7.62, 0.01));
    });
  });

  group('formatDistance', () {
    test('menos de 1 km se muestra en metros', () {
      expect(formatDistance(0.85), '850 m');
      expect(formatDistance(0.0), '0 m');
    });

    test('1 km o más se muestra con un decimal', () {
      expect(formatDistance(1.0), '1.0 km');
      expect(formatDistance(3.74), '3.7 km');
      expect(formatDistance(12.06), '12.1 km');
    });
  });
}
