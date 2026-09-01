import 'dart:async';
import 'package:flutter/foundation.dart';
import '../shared/models/category.dart' as tm;
import '../shared/models/destination.dart';
import '../core/services/supabase_service.dart';
import '../core/services/cache_service.dart';
import '../core/services/location_service.dart';
import '../core/utils/distance.dart';

/// 🏠 Home Provider
/// Manages home screen state: categories, destinations, featured content.
/// If Supabase doesn't respond (no internet, server down, etc.) it falls
/// back automatically to the last copy saved on the device (Hive) —
/// see CacheService. This implements CU-10 "Work Offline" from the
/// Manual Técnico.
class HomeProvider extends ChangeNotifier {
  HomeProvider() {
    loadInitialData();
  }

  final SupabaseService _service = SupabaseService.instance;
  final CacheService _cache = CacheService.instance;
  final LocationService _locationService = LocationService.instance;

  // Real location (or Guadalajara-center fallback) for "Nearby".
  double? _userLat;
  double? _userLng;
  final Map<String, double> _distanceByDestinationId = {};

  // State
  List<tm.Category> _categories = [];

  /// FULL, unfiltered catalog — used for "Nearby", which must not
  /// must not change when the user filters "All destinations" by
  /// change when the user filters "All destinations" by category.
  List<Destination> _allDestinations = [];

  /// List that does respond to the category filter ("All destinations").
  List<Destination> _destinations = [];
  List<Destination> _featuredDestinations = [];
  bool _isLoading = true;
  String? _error;
  bool _isOffline = false;

  // Getters
  List<tm.Category> get categories => _categories;
  List<Destination> get destinations => _destinations;
  List<Destination> get featuredDestinations => _featuredDestinations;
  bool get isLoading => _isLoading;
  String? get error => _error;

  /// true when the data shown comes from the local cache
  /// (no se pudo contactar a Supabase).
  bool get isOffline => _isOffline;

  /// Distance in km from the user to a destination (null if it hasn't
  /// been calculated yet, e.g. while GPS is being acquired).
  double? distanceTo(String destinationId) => _distanceByDestinationId[destinationId];

  /// The destinations closest to the user, sorted from nearest to
  /// farthest. Empty until the location is known. Always calculated
  /// over the full catalog, regardless of the active filter.
  List<Destination> get nearbyDestinations {
    if (_userLat == null || _userLng == null) return [];
    final sorted = [..._allDestinations]
      ..sort((a, b) =>
          (_distanceByDestinationId[a.id] ?? double.infinity)
              .compareTo(_distanceByDestinationId[b.id] ?? double.infinity));
    return sorted.take(6).toList();
  }

  /// Load initial data for home screen
  Future<void> loadInitialData() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final results = await Future.wait([
        _service.fetchCategories(),
        _service.fetchDestinations(),
        _service.fetchFeaturedDestinations(),
      ]);

      _categories = results[0] as List<tm.Category>;
      _destinations = results[1] as List<Destination>;
      _allDestinations = _destinations;
      _featuredDestinations = results[2] as List<Destination>;
      _isOffline = false;

      // Sync the local cache with the latest data from the server.
      unawaited(_cache.saveCategories(_categories));
      unawaited(_cache.saveDestinations(_destinations));

      unawaited(_loadUserLocationAndComputeDistances());
    } catch (e) {
      // No connection (or server error): try to serve from cache.
      final cachedDestinations = await _cache.loadDestinations();
      final cachedCategories = await _cache.loadCategories();

      if (cachedDestinations.isNotEmpty) {
        _destinations = cachedDestinations;
        _allDestinations = cachedDestinations;
        _featuredDestinations =
            cachedDestinations.where((d) => d.isFeatured).take(5).toList();
        _categories = cachedCategories;
        _isOffline = true;
        _error = null;
        unawaited(_loadUserLocationAndComputeDistances());
      } else {
        // No cache either: show the real error.
        _error = e.toString();
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Filter destinations by category
  Future<void> filterByCategory(int categoryId) async {
    _isLoading = true;
    notifyListeners();

    try {
      _destinations = await _service.fetchDestinations(categoryId: categoryId);
      _isOffline = false;
    } catch (e) {
      // Offline: filter locally over the cached copy.
      final cached = await _cache.loadDestinations();
      if (cached.isNotEmpty) {
        _destinations = categoryId == -1
            ? cached
            : cached.where((d) => d.categoryId == categoryId).toList();
        _isOffline = true;
      } else {
        _error = e.toString();
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Refresh data
  Future<void> refresh() => loadInitialData();

  /// Requests the device's real location and calculates the distance to
  /// each loaded destination. Runs in the background (it doesn't block
  /// the feed's first render): once it finishes, it notifies so the
  /// "Nearby" section appears.
  Future<void> _loadUserLocationAndComputeDistances() async {
    final (lat, lng) = await _locationService.getCurrentLatLng();
    _userLat = lat;
    _userLng = lng;

    _distanceByDestinationId.clear();
    for (final d in _allDestinations) {
      _distanceByDestinationId[d.id] = distanceKm(
        lat1: lat,
        lon1: lng,
        lat2: d.latitude,
        lon2: d.longitude,
      );
    }
    notifyListeners();
  }
}
