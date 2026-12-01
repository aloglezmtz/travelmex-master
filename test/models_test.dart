import 'package:flutter_test/flutter_test.dart';
import 'package:travelmex/shared/models/category.dart' as tm;
import 'package:travelmex/shared/models/destination.dart';
import 'package:travelmex/shared/models/favorite.dart';
import 'package:travelmex/shared/models/review.dart';
import 'package:travelmex/shared/models/visit.dart';

void main() {
  group('Category', () {
    test('fromMap y toMap son inversos', () {
      final map = {'id': 11, 'name': 'Cultura', 'icon_name': 'cultura'};
      final c = tm.Category.fromMap(map);
      expect(c.name, 'Cultura');
      expect(c.toMap(), map);
    });

    test('dos categorías con los mismos datos son iguales', () {
      final a = tm.Category.fromMap({'id': 1, 'name': 'Ocio', 'icon_name': 'ocio'});
      final b = tm.Category.fromMap({'id': 1, 'name': 'Ocio', 'icon_name': 'ocio'});
      expect(a, b);
      expect(a.hashCode, b.hashCode);
    });
  });

  group('Destination', () {
    final map = <String, dynamic>{
      'id': 'b1000000-0000-0000-0000-000000000001',
      'name': 'Catedral de Guadalajara',
      'description': 'Joya arquitectónica del centro histórico.',
      'location': 'Centro Histórico, Guadalajara',
      'price_per_night': 0,
      'rating_avg': 4.8,
      'image_url': 'https://example.com/catedral.jpg',
      'category_id': 4,
      'created_at': '2026-08-21T10:00:00.000Z',
      'latitude': 20.6771,
      'longitude': -103.34697,
      'is_featured': true,
      'tag': 'PATRIMONIO UNESCO',
    };

    test('fromMap interpreta todos los campos', () {
      final d = Destination.fromMap(map);
      expect(d.name, 'Catedral de Guadalajara');
      expect(d.pricePerNight, 0.0);
      expect(d.ratingAvg, 4.8);
      expect(d.categoryId, 4);
      expect(d.latitude, 20.6771);
      expect(d.isFeatured, isTrue);
      expect(d.tag, 'PATRIMONIO UNESCO');
    });

    test('rating_avg ausente se toma como 0.0 y is_featured como false', () {
      final sinOpcionales = Map<String, dynamic>.from(map)
        ..remove('rating_avg')
        ..remove('is_featured')
        ..remove('tag');
      final d = Destination.fromMap(sinOpcionales);
      expect(d.ratingAvg, 0.0);
      expect(d.isFeatured, isFalse);
      expect(d.tag, isNull);
    });

    test('toMap devuelve los mismos valores que entraron', () {
      final salida = Destination.fromMap(map).toMap();
      expect(salida['id'], map['id']);
      expect(salida['category_id'], 4);
      expect(salida['latitude'], 20.6771);
      expect(salida['tag'], 'PATRIMONIO UNESCO');
    });

    test('copyWith cambia solo el campo indicado', () {
      final d = Destination.fromMap(map);
      final otro = d.copyWith(name: 'Otro nombre');
      expect(otro.name, 'Otro nombre');
      expect(otro.id, d.id);
      expect(otro.latitude, d.latitude);
    });
  });

  group('Review', () {
    final map = <String, dynamic>{
      'id': 'r1',
      'destination_id': 'd1',
      'user_id': 'u1',
      'comment': 'Muy recomendable',
      'rating': 5,
      'created_at': '2026-09-01T12:00:00.000Z',
    };

    test('sin foto ni autor, los campos opcionales quedan en null', () {
      final r = Review.fromMap(map);
      expect(r.rating, 5);
      expect(r.imageUrl, isNull);
      expect(r.userName, isNull);
    });

    test('con image_url la foto se conserva y sobrevive al toMap', () {
      final r = Review.fromMap({...map, 'image_url': 'https://example.com/foto.jpg'});
      expect(r.imageUrl, 'https://example.com/foto.jpg');
      expect(r.toMap()['image_url'], 'https://example.com/foto.jpg');
    });

    test('copyWith conserva la foto si no se indica otra', () {
      final r = Review.fromMap({...map, 'image_url': 'https://example.com/foto.jpg'});
      expect(r.copyWith(comment: 'Editado').imageUrl, 'https://example.com/foto.jpg');
    });
  });

  group('Favorite y Visit', () {
    test('Favorite.fromMap y toMap conservan los datos', () {
      final f = Favorite.fromMap({
        'id': 'f1',
        'user_id': 'u1',
        'destination_id': 'd1',
        'created_at': '2026-09-05T08:30:00.000Z',
      });
      expect(f.userId, 'u1');
      expect(f.toMap()['destination_id'], 'd1');
    });

    test('Visit.fromMap interpreta visited_at', () {
      final v = Visit.fromMap({
        'id': 'v1',
        'user_id': 'u1',
        'destination_id': 'd1',
        'visited_at': '2026-09-06T09:00:00.000Z',
      });
      expect(v.destinationId, 'd1');
      expect(v.visitedAt.year, 2026);
    });
  });
}
