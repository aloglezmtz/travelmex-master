import 'package:flutter/foundation.dart';

/// 📍 Visit Model
/// Records that a user has opened a destination's detail screen at
/// least once. Powers the real "Visitas" stat and tab in the profile
/// (previously a hardcoded, fake number in the UI).
@immutable
class Visit {
  const Visit({
    required this.id,
    required this.userId,
    required this.destinationId,
    required this.visitedAt,
  });

  final String id;
  final String userId;
  final String destinationId;
  final DateTime visitedAt;

  factory Visit.fromMap(Map<String, dynamic> map) {
    return Visit(
      id: map['id'] as String,
      userId: map['user_id'] as String,
      destinationId: map['destination_id'] as String,
      visitedAt: DateTime.parse(map['visited_at'] as String),
    );
  }
}
