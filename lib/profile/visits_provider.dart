import 'package:flutter/foundation.dart';
import '../shared/models/destination.dart';
import '../core/services/supabase_service.dart';

/// 📍 Visits Provider
/// Real data behind the "Visitas" stat/tab in the profile — previously
/// a hardcoded number in the UI. A visit is recorded automatically
/// whenever the user opens a destination's detail screen.
class VisitsProvider extends ChangeNotifier {
  final SupabaseService _service = SupabaseService.instance;

  String? _userId;
  List<Destination> _visitedDestinations = [];
  bool _isLoading = false;

  List<Destination> get visitedDestinations => _visitedDestinations;
  bool get isLoading => _isLoading;
  int get count => _visitedDestinations.length;

  Future<void> setUser(String? userId) async {
    if (userId == _userId) return;
    _userId = userId;

    if (userId == null) {
      _visitedDestinations = [];
      notifyListeners();
      return;
    }
    await loadVisits();
  }

  Future<void> loadVisits() async {
    if (_userId == null) return;
    _isLoading = true;
    notifyListeners();

    try {
      _visitedDestinations = await _service.fetchVisitedDestinations(_userId!);
    } catch (_) {
      // Silencioso: "Visitas" es un dato complementario, no crítico.
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Registra que el usuario abrió el detalle de [destinationId] y
  /// refresca la lista local para que el conteo del perfil sea exacto
  /// de inmediato (sin esperar a que el usuario navegue al perfil).
  Future<void> recordVisit(String destinationId) async {
    if (_userId == null) return;
    await _service.recordVisit(userId: _userId!, destinationId: destinationId);
    final alreadyVisited =
        _visitedDestinations.any((d) => d.id == destinationId);
    if (!alreadyVisited) {
      await loadVisits();
    }
  }
}
