import 'package:flutter/foundation.dart';
import '../shared/models/review.dart';
import '../core/services/supabase_service.dart';

enum ReviewsFilter { todas, cincoEstrellas, cuatroOMas, conFoto, recientes }

/// ⭐ Reviews Provider
/// Powers the "Reviews" screen (global feed, like the
/// appPresentacion.html prototype): reviews from every destination with
/// quick filters by rating, photo, and recency.
class ReviewsProvider extends ChangeNotifier {
  ReviewsProvider() {
    loadReviews();
  }

  final SupabaseService _service = SupabaseService.instance;

  List<Review> _reviews = [];
  bool _isLoading = true;
  String? _error;
  ReviewsFilter _filter = ReviewsFilter.todas;

  List<Review> get reviews => _reviews;
  bool get isLoading => _isLoading;
  String? get error => _error;
  ReviewsFilter get filter => _filter;

  Future<void> loadReviews() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      switch (_filter) {
        case ReviewsFilter.todas:
        case ReviewsFilter.recientes:
          _reviews = await _service.fetchAllReviews();
          break;
        case ReviewsFilter.cincoEstrellas:
          _reviews = await _service.fetchAllReviews(minRating: 5);
          break;
        case ReviewsFilter.cuatroOMas:
          _reviews = await _service.fetchAllReviews(minRating: 4);
          break;
        case ReviewsFilter.conFoto:
          _reviews = await _service.fetchAllReviews(onlyWithPhoto: true);
          break;
      }
      // "Recientes" already comes sorted by date from the server;
      // the rest of the filters keep the same default order.
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void setFilter(ReviewsFilter filter) {
    if (_filter == filter) return;
    _filter = filter;
    loadReviews();
  }

  Future<void> refresh() => loadReviews();
}
