import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'reviews_provider.dart';
import '../shared/widgets/review_card.dart';
import '../shared/widgets/error_view.dart';
import '../shared/widgets/empty_view.dart';
import '../shared/widgets/shimmer_loading.dart';
import '../core/theme/app_theme.dart';

/// ⭐ "Reviews" screen — global feed of what travelers say about
/// Guadalajara, just like the main tab in the HTML prototype.
class ReviewsScreen extends StatelessWidget {
  const ReviewsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => ReviewsProvider(),
      child: Scaffold(
        backgroundColor: TmColors.grey50,
        body: SafeArea(
          child: Consumer<ReviewsProvider>(
            builder: (context, provider, child) {
              return CustomScrollView(
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                    sliver: SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Reseñas',
                            style: TmTheme.light.textTheme.headlineMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Lo que dicen los viajeros de Guadalajara',
                            style: TmTheme.light.textTheme.bodyMedium?.copyWith(
                              color: TmColors.grey500,
                            ),
                          ),
                          const SizedBox(height: 16),
                          _FilterChips(provider: provider),
                        ],
                      ),
                    ),
                  ),
                  if (provider.isLoading)
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      sliver: SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (context, index) => Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: ShimmerLoading(
                              child: Container(
                                height: 140,
                                decoration: BoxDecoration(
                                  color: TmColors.white,
                                  borderRadius: BorderRadius.circular(TmRadius.lg),
                                ),
                              ),
                            ),
                          ),
                          childCount: 4,
                        ),
                      ),
                    )
                  else if (provider.error != null)
                    SliverToBoxAdapter(
                      child: SizedBox(
                        height: 300,
                        child: ErrorView(
                          error: provider.error!,
                          onRetry: () => provider.refresh(),
                        ),
                      ),
                    )
                  else if (provider.reviews.isEmpty)
                      const SliverToBoxAdapter(
                        child: SizedBox(
                          height: 300,
                          child: EmptyView(
                            icon: Icons.rate_review_outlined,
                            title: 'Todavía no hay reseñas',
                            subtitle: 'Sé el primero en compartir tu experiencia',
                          ),
                        ),
                      )
                    else
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
                        sliver: SliverList(
                          delegate: SliverChildBuilderDelegate(
                            (context, index) => Padding(
                              padding: const EdgeInsets.only(bottom: 16),
                              child: ReviewCard(
                                review: provider.reviews[index],
                                showDestinationName: true,
                              ),
                            ),
                            childCount: provider.reviews.length,
                          ),
                        ),
                      ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _FilterChips extends StatelessWidget {
  const _FilterChips({required this.provider});

  final ReviewsProvider provider;

  @override
  Widget build(BuildContext context) {
    final options = <(ReviewsFilter, String)>[
      (ReviewsFilter.todas, 'Todas'),
      (ReviewsFilter.cincoEstrellas, '★★★★★ 5'),
      (ReviewsFilter.cuatroOMas, '★★★★ 4+'),
      (ReviewsFilter.conFoto, 'Con foto'),
      (ReviewsFilter.recientes, 'Recientes'),
    ];

    return SizedBox(
      height: 36,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: options.length,
        separatorBuilder: (context, index) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final (filter, label) = options[index];
          final isSelected = provider.filter == filter;
          return GestureDetector(
            onTap: () => provider.setFilter(filter),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: isSelected ? TmColors.primary : TmColors.white,
                borderRadius: BorderRadius.circular(TmRadius.full),
                border: Border.all(
                  color: isSelected ? TmColors.primary : TmColors.grey200,
                ),
              ),
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: isSelected ? TmColors.white : TmColors.grey600,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
