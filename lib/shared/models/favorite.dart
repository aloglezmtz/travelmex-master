import 'package:flutter/foundation.dart';

/// ❤️ Favorite Model
/// User ↔ destination relationship for a saved favorite
@immutable
class Favorite {
  const Favorite({
    required this.id,
    required this.userId,
    required this.destinationId,
    required this.createdAt,
  });

  final String id;
  final String userId;
  final String destinationId;
  final DateTime createdAt;

  factory Favorite.fromMap(Map<String, dynamic> map) {
    return Favorite(
      id: map['id'] as String,
      userId: map['user_id'] as String,
      destinationId: map['destination_id'] as String,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'user_id': userId,
      'destination_id': destinationId,
      'created_at': createdAt.toIso8601String(),
    };
  }
}
