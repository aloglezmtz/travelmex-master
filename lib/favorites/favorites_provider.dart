import 'package:flutter/foundation.dart';
import '../shared/models/destination.dart';
import '../core/services/supabase_service.dart';

/// ❤️ Favorites Provider
/// Keeps in memory the set of favorite destination IDs for the
/// authenticated user, so the heart icon paints instantly on any
/// screen (Home, Search, Map, Details) without re-querying Supabase.
class FavoritesProvider extends ChangeNotifier {
  final SupabaseService _service = SupabaseService.instance;

  String? _userId;
  Set<String> _favoriteIds = {};
  List<Destination> _favoriteDestinations = [];
  bool _isLoading = false;
  String? _error;

  Set<String> get favoriteIds => _favoriteIds;
  List<Destination> get favoriteDestinations => _favoriteDestinations;
  bool get isLoading => _isLoading;
  String? get error => _error;
  int get count => _favoriteIds.length;

  bool isFavorite(String destinationId) => _favoriteIds.contains(destinationId);

  /// Must be called whenever the authenticated user changes (login/logout).
  /// Safe to call on every rebuild: it's a no-op if the user
  /// is already the same as last time.
  Future<void> setUser(String? userId) async {
    if (userId == _userId) return;
    _userId = userId;

    if (userId == null) {
      _favoriteIds = {};
      _favoriteDestinations = [];
      notifyListeners();
      return;
    }
    await loadFavorites();
  }

  Future<void> loadFavorites() async {
    if (_userId == null) return;
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final results = await Future.wait([
        _service.fetchFavoriteIds(_userId!),
        _service.fetchFavoriteDestinations(_userId!),
      ]);
      _favoriteIds = results[0] as Set<String>;
      _favoriteDestinations = results[1] as List<Destination>;
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Toggles the favorite state with an optimistic UI update.
  Future<void> toggleFavorite(String destinationId) async {
    if (_userId == null) return;

    final wasFavorite = _favoriteIds.contains(destinationId);

    // Optimistic update
    if (wasFavorite) {
      _favoriteIds.remove(destinationId);
      _favoriteDestinations.removeWhere((d) => d.id == destinationId);
    } else {
      _favoriteIds.add(destinationId);
    }
    notifyListeners();

    try {
      if (wasFavorite) {
        await _service.removeFavorite(userId: _userId!, destinationId: destinationId);
      } else {
        await _service.addFavorite(userId: _userId!, destinationId: destinationId);
        // Refresh the full list to get the Destination object.
        _favoriteDestinations = await _service.fetchFavoriteDestinations(_userId!);
        notifyListeners();
      }
    } catch (e) {
      // Revert if the server call failed
      if (wasFavorite) {
        _favoriteIds.add(destinationId);
      } else {
        _favoriteIds.remove(destinationId);
      }
      _error = e.toString();
      notifyListeners();
    }
  }
}
