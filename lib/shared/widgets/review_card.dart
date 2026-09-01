import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../core/theme/app_theme.dart';
import '../models/review.dart';

/// ⭐ ReviewCard
/// Card widget for displaying individual reviews
class ReviewCard extends StatelessWidget {
  const ReviewCard({
    super.key,
    required this.review,
    this.showDestinationName = false,
  });

  final Review review;

  /// Shows the name of the reviewed destination (for the global
  /// "Reviews" feed). Inside a destination's detail screen it is already
  /// obvious which one it is, so it is left false there.
  final bool showDestinationName;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: TmColors.white,
        borderRadius: BorderRadius.circular(TmRadius.lg),
        boxShadow: [TmShadows.card],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: TmColors.grey100,
                backgroundImage: review.userAvatar != null ? NetworkImage(review.userAvatar!) : null,
                child: review.userAvatar == null
                    ? const Icon(Icons.person, color: TmColors.grey500)
                    : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      review.userName ?? 'Usuario',
                      style: TmTheme.light.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: List.generate(5, (index) {
                        return Icon(
                          index < review.rating ? Icons.star : Icons.star_border,
                          color: TmColors.accent,
                          size: 16,
                        );
                      }),
                    ),
                    if (showDestinationName && review.destinationName != null) ...[
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(Icons.place, size: 13, color: TmColors.grey500),
                          const SizedBox(width: 3),
                          Flexible(
                            child: Text(
                              review.destinationName!,
                              style: TmTheme.light.textTheme.bodySmall?.copyWith(
                                color: TmColors.grey500,
                                fontWeight: FontWeight.w600,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              Text(
                _formatDate(review.createdAt),
                style: TmTheme.light.textTheme.bodySmall?.copyWith(
                  color: TmColors.grey500,
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          Text(
            review.comment,
            style: TmTheme.light.textTheme.bodyMedium?.copyWith(
              height: 1.5,
            ),
          ),

          if (review.imageUrl != null) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(TmRadius.md),
              child: CachedNetworkImage(
                imageUrl: review.imageUrl!,
                height: 180,
                width: double.infinity,
                fit: BoxFit.cover,
                placeholder: (context, url) => Container(
                  height: 180,
                  color: TmColors.grey200,
                  child: const Center(child: CircularProgressIndicator()),
                ),
                errorWidget: (context, url, error) => Container(
                  height: 180,
                  color: TmColors.grey200,
                  child: const Icon(Icons.image_not_supported,
                      color: TmColors.grey400),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _formatDate(DateTime? date) {
    if (date == null) return '';
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays == 0) {
      return 'Hoy';
    } else if (difference.inDays == 1) {
      return 'Ayer';
    } else if (difference.inDays < 7) {
      return 'Hace ${difference.inDays} días';
    } else {
      return '${date.day}/${date.month}/${date.year}';
    }
  }
}

