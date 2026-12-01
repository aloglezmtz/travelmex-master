import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import '../shared/models/destination.dart';
import '../shared/models/review.dart';
import '../core/services/supabase_service.dart';

/// 📋 Details Provider
/// Manages destination details screen: destination data, reviews
class DetailsProvider extends ChangeNotifier {
  DetailsProvider(String destinationId) {
    loadDestination(destinationId);
  }

  final SupabaseService _service = SupabaseService.instance;

  // State
  Destination? _destination;
  String? _categoryName;
  List<Review> _reviews = [];
  bool _isLoading = true;
  String? _error;
  String? _submitError; // error al PUBLICAR (no reemplaza la pantalla)

  // Getters
  Destination? get destination => _destination;
  String? get categoryName => _categoryName;
  List<Review> get reviews => _reviews;
  bool get isLoading => _isLoading;
  String? get error => _error;
  String? get submitError => _submitError;

  /// Load destination with reviews
  Future<void> loadDestination(String destinationId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final data = await _service.fetchDestinationWithReviews(destinationId);
      _destination = data['destination'] as Destination;
      _reviews = data['reviews'] as List<Review>;

      // El nombre de categoría es solo para las 3 etiquetas tipo
      // píldora del encabezado — si falla, la pantalla igual funciona.
      try {
        final categories = await _service.fetchCategories();
        _categoryName = categories
            .firstWhere((c) => c.id == _destination!.categoryId)
            .name;
      } catch (_) {
        _categoryName = null;
      }
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Add a new review (with an optional photo)
  Future<bool> addReview({
    required String userId,
    required String comment,
    required int rating,
    Uint8List? imageBytes,
    String? imageExtension,
  }) async {
    if (_destination == null) return false;
    _submitError = null;

    try {
      final newReview = await _service.addReview(
        destinationId: _destination!.id,
        userId: userId,
        comment: comment,
        rating: rating,
        imageBytes: imageBytes,
        imageExtension: imageExtension,
      );

      _reviews.insert(0, newReview);
      notifyListeners();
      return true;
    } catch (e) {
      _submitError = _friendlyReviewError(e);
      notifyListeners();
      return false;
    }
  }

  String _friendlyReviewError(Object e) {
    final m = e.toString();
    if (m.contains('23505') || m.contains('duplicate key')) {
      return 'Ya dejaste una reseña en este lugar.';
    }
    if (m.contains('23503') || m.contains('foreign key')) {
      return 'Tu perfil aún no existe en la base de datos. Cierra sesión, vuelve a entrar y aplica sql/migration_perfil_automatico.sql.';
    }
    if (m.contains('42501') || m.contains('row-level security')) {
      return 'No tienes permiso para publicar. Inicia sesión de nuevo.';
    }
    if (m.contains('Bucket not found') || m.contains('storage')) {
      return 'No se pudo subir la foto (revisa el bucket "reviews" en Supabase Storage).';
    }
    return 'No se pudo publicar la reseña. Intenta de nuevo.';
  }

  /// Refresh reviews
  Future<void> refreshReviews() async {
    if (_destination == null) return;

    try {
      _reviews = await _service.fetchReviews(_destination!.id);
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }
}