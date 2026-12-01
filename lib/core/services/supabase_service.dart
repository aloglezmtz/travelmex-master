import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../shared/models/category.dart' as tm;
import '../../shared/models/destination.dart';
import '../../shared/models/review.dart';
import '../../shared/models/user_profile.dart';
import '../../shared/models/favorite.dart';

/// 🗄️ Supabase Service
/// Singleton service for all database operations
class SupabaseService {
  static final SupabaseService _instance = SupabaseService._internal();
  static SupabaseService get instance => _instance;

  SupabaseService._internal();

  SupabaseClient get _client => Supabase.instance.client;

  /// 📂 Categories Operations

  /// Fetch all categories
  Future<List<tm.Category>> fetchCategories() async {
    try {
      final response = await _client.from('categories').select().order('name');

      return response.map((json) => tm.Category.fromMap(json)).toList();
    } catch (e) {
      throw Exception('Failed to fetch categories: $e');
    }
  }

  /// 📍 Destinations Operations

  /// Fetch all destinations with optional category filter
  Future<List<Destination>> fetchDestinations({int? categoryId}) async {
    try {
      var query = _client.from('destinations').select();

      if (categoryId != null && categoryId != -1) {
        query = query.eq('category_id', categoryId);
      }

      final response = await query
          .order('rating_avg', ascending: false)
          .order('created_at', ascending: false);

      return response.map((json) => Destination.fromMap(json)).toList();
    } catch (e) {
      throw Exception('Failed to fetch destinations: $e');
    }
  }

  /// Fetch featured destinations
  Future<List<Destination>> fetchFeaturedDestinations() async {
    try {
      final response = await _client
          .from('destinations')
          .select()
          .eq('is_featured', true)
          .order('rating_avg', ascending: false)
          .limit(5);

      return response.map((json) => Destination.fromMap(json)).toList();
    } catch (e) {
      throw Exception('Failed to fetch featured destinations: $e');
    }
  }

  /// Fetch destination by ID
  Future<Destination> fetchDestinationById(String id) async {
    try {
      final response =
          await _client.from('destinations').select().eq('id', id).single();

      return Destination.fromMap(response);
    } catch (e) {
      throw Exception('Failed to fetch destination: $e');
    }
  }

  /// Search destinations by name or location
  Future<List<Destination>> searchDestinations(String query) async {
    try {
      final response = await _client
          .from('destinations')
          .select()
          .or('name.ilike.%$query%,location.ilike.%$query%')
          .order('rating_avg', ascending: false);

      return response.map((json) => Destination.fromMap(json)).toList();
    } catch (e) {
      throw Exception('Failed to search destinations: $e');
    }
  }

  /// ⭐ Reviews Operations

  /// Fetch reviews for a destination
  Future<List<Review>> fetchReviews(String destinationId) async {
    try {
      final response = await _client
          .from('reviews')
          .select('*, profiles:user_id(name, avatar_url)')
          .eq('destination_id', destinationId)
          .order('created_at', ascending: false);

      return response
          .map((json) => Review.fromMap({
                ...json,
                'user_name': json['profiles']?['name'],
                'user_avatar': json['profiles']?['avatar_url'],
              }))
          .toList();
    } catch (e) {
      throw Exception('Failed to fetch reviews: $e');
    }
  }

  /// Fetch reviews created by a user
  Future<List<Review>> fetchReviewsByUser(String userId) async {
    try {
      final response = await _client
          .from('reviews')
          .select('*, profiles:user_id(name, avatar_url), destinations:destination_id(name)') // ✅ join
          .eq('user_id', userId)
          .order('created_at', ascending: false);

      return response
          .map((json) => Review.fromMap({
        ...json,
        'user_name': json['profiles']?['name'],
        'user_avatar': json['profiles']?['avatar_url'],
        'destination_name': json['destinations']?['name'], // ✅
      }))
          .toList();
    } catch (e) {
      throw Exception('Failed to fetch user reviews: $e');
    }
  }

  /// 🌎 Global reviews feed (the prototype's "Reviews" screen).
  /// Fetches reviews from EVERY destination with optional filters.
  Future<List<Review>> fetchAllReviews({
    int? minRating,
    bool onlyWithPhoto = false,
    int limit = 50,
  }) async {
    try {
      var query = _client
          .from('reviews')
          .select('*, profiles:user_id(name, avatar_url), destinations:destination_id(name)');

      if (minRating != null) {
        query = query.gte('rating', minRating);
      }
      if (onlyWithPhoto) {
        query = query.not('image_url', 'is', null);
      }

      final response =
          await query.order('created_at', ascending: false).limit(limit);

      return response
          .map((json) => Review.fromMap({
                ...json,
                'user_name': json['profiles']?['name'],
                'user_avatar': json['profiles']?['avatar_url'],
                'destination_name': json['destinations']?['name'],
              }))
          .toList();
    } catch (e) {
      throw Exception('Failed to fetch reviews feed: $e');
    }
  }

  /// Add a new review (with an optional photo)
  Future<Review> addReview({
    required String destinationId,
    required String userId,
    required String comment,
    required int rating,
    Uint8List? imageBytes,
    String? imageExtension,
  }) async {
    try {
      String? imageUrl;
      if (imageBytes != null) {
        imageUrl = await uploadReviewImage(
          userId: userId,
          bytes: imageBytes,
          extension: imageExtension ?? 'jpg',
        );
      }

      final response = await _client
          .from('reviews')
          .insert({
            'destination_id': destinationId,
            'user_id': userId,
            'comment': comment,
            'rating': rating,
            if (imageUrl != null) 'image_url': imageUrl,
          })
          .select('*, profiles:user_id(name, avatar_url)')
          .single();

      return Review.fromMap({
        ...response,
        'user_name': response['profiles']?['name'],
        'user_avatar': response['profiles']?['avatar_url'],
      });
    } catch (e) {
      throw Exception('Failed to add review: $e');
    }
  }

  /// 📸 Uploads a review photo to the "reviews" bucket in Supabase Storage
  /// and returns the public URL. Requires the
  /// sql/migration_favoritos_fotos.sql migration (bucket + policies) to be applied.
  Future<String> uploadReviewImage({
    required String userId,
    required Uint8List bytes,
    String extension = 'jpg',
  }) async {
    try {
      final fileName =
          '${DateTime.now().millisecondsSinceEpoch}.$extension';
      final path = '$userId/$fileName';

      await _client.storage.from('reviews').uploadBinary(
            path,
            bytes,
            fileOptions: FileOptions(
              contentType: 'image/$extension',
              upsert: true,
            ),
          );

      return _client.storage.from('reviews').getPublicUrl(path);
    } catch (e) {
      throw Exception('Failed to upload review image: $e');
    }
  }

  /// Sube la foto de perfil al bucket "reviews" (carpeta del usuario, que
  /// ya tiene política) y devuelve la URL pública.
  Future<String> uploadAvatar({
    required String userId,
    required Uint8List bytes,
    String extension = 'jpg',
  }) async {
    try {
      final ext = extension.toLowerCase() == 'jpg' ? 'jpeg' : extension.toLowerCase();
      final path = '$userId/avatar_${DateTime.now().millisecondsSinceEpoch}.$extension';
      await _client.storage.from('reviews').uploadBinary(
            path,
            bytes,
            fileOptions: FileOptions(contentType: 'image/$ext', upsert: true),
          );
      return _client.storage.from('reviews').getPublicUrl(path);
    } catch (e) {
      throw Exception('Failed to upload avatar: $e');
    }
  }

  /// ❤️ Favorites Operations

  /// Fetch the set of destination IDs the user has marked as favorite.
  Future<Set<String>> fetchFavoriteIds(String userId) async {
    try {
      final response = await _client
          .from('favorites')
          .select('destination_id')
          .eq('user_id', userId);

      return response
          .map((json) => json['destination_id'] as String)
          .toSet();
    } catch (e) {
      if (_isMissingTable(e, 'favorites')) return {};
      throw Exception('Failed to fetch favorites: $e');
    }
  }

  /// Fetch full destination objects the user has saved as favorites.
  Future<List<Destination>> fetchFavoriteDestinations(String userId) async {
    try {
      final response = await _client
          .from('favorites')
          .select('destinations(*)')
          .eq('user_id', userId)
          .order('created_at', ascending: false);

      return response
          .where((json) => json['destinations'] != null)
          .map((json) =>
              Destination.fromMap(json['destinations'] as Map<String, dynamic>))
          .toList();
    } catch (e) {
      if (_isMissingTable(e, 'favorites')) return [];
      throw Exception('Failed to fetch favorite destinations: $e');
    }
  }

  /// Add a destination to the user's favorites.
  Future<void> addFavorite({
    required String userId,
    required String destinationId,
  }) async {
    try {
      await _client.from('favorites').insert({
        'user_id': userId,
        'destination_id': destinationId,
      });
    } catch (e) {
      throw Exception('Failed to add favorite: $e');
    }
  }

  /// Remove a destination from the user's favorites.
  Future<void> removeFavorite({
    required String userId,
    required String destinationId,
  }) async {
    try {
      await _client
          .from('favorites')
          .delete()
          .eq('user_id', userId)
          .eq('destination_id', destinationId);
    } catch (e) {
      throw Exception('Failed to remove favorite: $e');
    }
  }

  bool _isMissingTable(Object error, String tableName) {
    return error is PostgrestException &&
        error.code == 'PGRST205' &&
        error.message.contains('public.$tableName');
  }

  /// 🔄 Realtime Subscriptions

  /// Subscribe to reviews for a destination
  Stream<List<Review>> subscribeToReviews(String destinationId) {
    return _client
        .from('reviews')
        .stream(primaryKey: ['id'])
        .eq('destination_id', destinationId)
        .order('created_at', ascending: false)
        .map((data) => data.map((json) => Review.fromMap(json)).toList());
  }

  /// Subscribe to destination rating changes
  Stream<Destination> subscribeToDestinationRating(String destinationId) {
    return _client
        .from('destinations')
        .stream(primaryKey: ['id'])
        .eq('id', destinationId)
        .map((data) => data.isNotEmpty
            ? Destination.fromMap(data.first)
            : throw Exception('Destination not found'));
  }

  /// 🧩 Combined Operations

  /// Fetch destination with reviews
  Future<Map<String, dynamic>> fetchDestinationWithReviews(
      String destinationId) async {
    try {
      final results = await Future.wait([
        fetchDestinationById(destinationId),
        fetchReviews(destinationId),
      ]);

      return {
        'destination': results[0] as Destination,
        'reviews': results[1] as List<Review>,
      };
    } catch (e) {
      throw Exception('Failed to fetch destination with reviews: $e');
    }
  }

  /// 🗺️ Map Operations

  /// Fetch destinations within bounds (for map clustering)
  Future<List<Destination>> fetchDestinationsInBounds({
    required double northEastLat,
    required double northEastLng,
    required double southWestLat,
    required double southWestLng,
  }) async {
    try {
      final response = await _client
          .from('destinations')
          .select()
          .gte('latitude', southWestLat)
          .lte('latitude', northEastLat)
          .gte('longitude', southWestLng)
          .lte('longitude', northEastLng);

      return response.map((json) => Destination.fromMap(json)).toList();
    } catch (e) {
      throw Exception('Failed to fetch destinations in bounds: $e');
    }
  }

  /// 👤 Profile Operations
  ///
  /// El perfil se guarda en dos tablas por privacidad:
  /// - "profiles": public (name, photo, bio, location) — visible to
  ///   any user, needed to display review authors.
  /// - "profiles_private": private (email, phone) — RLS restricts
  ///   reading to only the row's owner.
  /// Ver sql/migration_privacidad.sql.

  Future<UserProfile?> fetchProfileByUserId(String userId) async {
    try {
      final publicData = await _client
          .from('profiles')
          .select()
          .eq('id', userId)
          .maybeSingle();

      if (publicData == null) return null;

      // The email can only be read if you're the owner (RLS). If the
      // query is about another user, this returns null and that's fine:
      // fetchProfileByUserId is currently only used for the signed-in user.
      String email = '';
      try {
        final privateData = await _client
            .from('profiles_private')
            .select('email, phone')
            .eq('id', userId)
            .maybeSingle();
        email = privateData?['email'] as String? ?? '';
      } catch (_) {
        // No access (not the owner) or the table hasn't been migrated yet.
      }

      return UserProfile.fromMap({...publicData, 'email': email});
    } catch (e) {
      if (e is PostgrestException &&
          e.code == 'PGRST205' &&
          e.message.contains("public.profiles") == true) {
        throw Exception(
          'Error de base de datos: la tabla "profiles" no existe. Ejecuta sql/schema.sql en tu proyecto Supabase.',
        );
      }
      throw Exception('Failed to load profile: $e');
    }
  }

  Future<UserProfile> upsertProfile({
    required String userId,
    required String email,
    String? name,
    String? avatarUrl,
    String? bio,      // ✅ nuevo
    String? location, // ✅ nuevo
    String? phone,
  }) async {
    try {
      final response = await _client
          .from('profiles')
          .upsert({
        'id': userId,
        // Solo se envían los campos recibidos: antes un null borraba
        // la biografía, ubicación o foto ya guardadas.
        if (name != null) 'name': name,
        if (avatarUrl != null) 'avatar_url': avatarUrl,
        if (bio != null) 'bio': bio,
        if (location != null) 'location': location,
      }, onConflict: 'id')
          .select()
          .maybeSingle();

      if (response == null) {
        throw Exception('Failed to upsert profile: no response returned.');
      }

      // The email/phone are stored separately, in the private table.
      await _client.from('profiles_private').upsert({
        'id': userId,
        'email': email,
        if (phone != null) 'phone': phone,
      }, onConflict: 'id');

      return UserProfile.fromMap({...response, 'email': email});
    } catch (e) {
      if (e is PostgrestException &&
          e.code == 'PGRST205' &&
          e.message.contains("public.profiles") == true) {
        throw Exception(
          'Error de base de datos: la tabla "profiles" no existe. Ejecuta sql/schema.sql en tu proyecto Supabase.',
        );
      }
      throw Exception('Failed to upsert profile: $e');
    }
  }

  /// 📍 Visits Operations
  ///
  /// Records that a user opened a destination's detail screen, so the
  /// profile's "Visitas" stat/tab reflects real data instead of a
  /// hardcoded number. One row per (user, destination) — reopening the
  /// same place doesn't create duplicate visits, just bumps the date.

  Future<void> recordVisit({
    required String userId,
    required String destinationId,
  }) async {
    try {
      await _client.from('visits').upsert({
        'user_id': userId,
        'destination_id': destinationId,
        'visited_at': DateTime.now().toIso8601String(),
      }, onConflict: 'user_id,destination_id');
    } catch (e) {
      // Don't block the details screen if this fails (e.g. the table
      // hasn't been migrated yet); we just lose this one visit record.
      if (_isMissingTable(e, 'visits')) return;
      debugPrint('Failed to record visit: $e');
    }
  }

  Future<List<Destination>> fetchVisitedDestinations(String userId) async {
    try {
      final response = await _client
          .from('visits')
          .select('destinations(*)')
          .eq('user_id', userId)
          .order('visited_at', ascending: false);

      return response
          .where((json) => json['destinations'] != null)
          .map((json) =>
              Destination.fromMap(json['destinations'] as Map<String, dynamic>))
          .toList();
    } catch (e) {
      if (_isMissingTable(e, 'visits')) return [];
      throw Exception('Failed to fetch visited destinations: $e');
    }
  }

  Future<int> fetchVisitCount(String userId) async {
    try {
      final response =
          await _client.from('visits').select('id').eq('user_id', userId);
      return response.length;
    } catch (e) {
      if (_isMissingTable(e, 'visits')) return 0;
      throw Exception('Failed to fetch visit count: $e');
    }
  }

  /// 📍 Add Destination
  /// Permite a cualquier usuario autenticado dar de alta un destino
  /// nuevo desde la app (pantalla "Agregar destino"), en vez de tener
  /// que escribir SQL a mano en Supabase. Requiere la migración
  /// sql/migration_agregar_destinos.sql (política INSERT + columna
  /// created_by).
  Future<Destination> addDestination({
    required String name,
    required String description,
    required String location,
    required int categoryId,
    required double latitude,
    required double longitude,
    required String imageUrl,
    required double price,
    required String createdByUserId,
  }) async {
    try {
      final response = await _client
          .from('destinations')
          .insert({
            'name': name,
            'description': description,
            'location': location,
            'category_id': categoryId,
            'latitude': latitude,
            'longitude': longitude,
            'image_url': imageUrl,
            'price_per_night': price,
            'is_featured': false,
            'created_by': createdByUserId,
          })
          .select()
          .single();

      return Destination.fromMap(response);
    } catch (e) {
      throw Exception('Failed to add destination: $e');
    }
  }

  /// Reutiliza el mismo bucket "reviews" para las fotos de portada de
  /// destinos agregados desde la app (evita crear un bucket adicional
  /// solo para esto).
  Future<String> uploadDestinationImage({
    required String userId,
    required Uint8List bytes,
    String extension = 'jpg',
  }) async {
    try {
      final fileName = 'destination_${DateTime.now().millisecondsSinceEpoch}.$extension';
      final path = '$userId/$fileName';

      await _client.storage.from('reviews').uploadBinary(
            path,
            bytes,
            fileOptions: FileOptions(
              contentType: 'image/$extension',
              upsert: true,
            ),
          );

      return _client.storage.from('reviews').getPublicUrl(path);
    } catch (e) {
      throw Exception('Failed to upload destination image: $e');
    }
  }
}
