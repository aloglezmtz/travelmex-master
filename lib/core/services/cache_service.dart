import 'package:hive_flutter/hive_flutter.dart';
import '../../shared/models/category.dart';
import '../../shared/models/destination.dart';

/// 💾 Cache Service
/// Saves the last known copy of destinations and categories on the
/// device (Hive), so the app stays usable without an internet connection.
/// Pattern: "Connectivity Detection with Local Cache Fallback"
/// (see Manual Técnico, sections 6.5 and 8).
class CacheService {
  static final CacheService _instance = CacheService._internal();
  static CacheService get instance => _instance;
  CacheService._internal();

  static const String _boxName = 'travelmex_cache';
  static const String _destinationsKey = 'destinations';
  static const String _categoriesKey = 'categories';
  static const String _lastSyncKey = 'last_sync';

  Future<Box> _openBox() async {
    if (Hive.isBoxOpen(_boxName)) return Hive.box(_boxName);
    return Hive.openBox(_boxName);
  }

  /// Saves the most recent destinations list fetched from Supabase.
  Future<void> saveDestinations(List<Destination> destinations) async {
    final box = await _openBox();
    await box.put(
      _destinationsKey,
      destinations.map((d) => d.toMap()).toList(),
    );
    await box.put(_lastSyncKey, DateTime.now().toIso8601String());
  }

  /// Returns the destinations saved during the last successful sync.
  /// Returns an empty list if there has never been a sync.
  Future<List<Destination>> loadDestinations() async {
    final box = await _openBox();
    final raw = box.get(_destinationsKey);
    if (raw == null) return [];
    return (raw as List)
        .map((e) => Destination.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<void> saveCategories(List<Category> categories) async {
    final box = await _openBox();
    await box.put(
      _categoriesKey,
      categories.map((c) => c.toMap()).toList(),
    );
  }

  Future<List<Category>> loadCategories() async {
    final box = await _openBox();
    final raw = box.get(_categoriesKey);
    if (raw == null) return [];
    return (raw as List)
        .map((e) => Category.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  /// Date/time of the last successful sync with Supabase, or null
  /// if this device has never had a successful connection.
  Future<DateTime?> lastSync() async {
    final box = await _openBox();
    final raw = box.get(_lastSyncKey) as String?;
    return raw != null ? DateTime.parse(raw) : null;
  }

  /// Whether there's saved data to work offline.
  Future<bool> hasCache() async {
    final box = await _openBox();
    return box.containsKey(_destinationsKey);
  }
}
