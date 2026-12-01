import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'home_provider.dart';
import '../auth/auth_provider.dart';
import '../search/search_screen.dart';
import '../destination/details_screen.dart';
import '../shared/widgets/travel_card.dart';
import '../shared/widgets/category_chip.dart';
import '../shared/widgets/shimmer_loading.dart';
import '../shared/widgets/error_view.dart';
import '../shared/widgets/empty_view.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/distance.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int? _selectedCategoryId;

  @override
  Widget build(BuildContext context) {
    // ✅ Consumer only — the Provider itself lives in main.dart
    return Consumer<HomeProvider>(
      builder: (context, provider, child) {
        return Scaffold(
          body: CustomScrollView(
            slivers: [
              _buildSliverAppBar(context),
              SliverToBoxAdapter(
                child: provider.isLoading
                    ? _buildLoadingView()
                    : provider.error != null
                    ? _buildErrorView(provider)
                    : _buildContent(provider),
              ),
            ],
          ),
        );
      },
    );
  }

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Hola, buenos días';
    if (hour < 19) return 'Hola, buenas tardes';
    return 'Hola, buenas noches';
  }

  Widget _buildSliverAppBar(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final nombre = auth.profile?.name?.split(' ').first ?? 'viajero';
    final iniciales = (auth.profile?.name?.trim().isNotEmpty ?? false)
        ? auth.profile!.name!
            .trim()
            .split(RegExp(r'\s+'))
            .map((p) => p[0])
            .take(2)
            .join()
            .toUpperCase()
        : '👋';

    return SliverAppBar(
      expandedHeight: 190,
      floating: false,
      pinned: true,
      backgroundColor: TmColors.primary,
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [TmColors.primaryDark, TmColors.primary],
            ),
          ),
          child: Stack(
            children: [
              Positioned.fill(
                child: Opacity(
                  opacity: 0.1,
                  child: Image.asset(
                    'assets/images/pattern.png',
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Container(),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Text(
                            '${_greeting()} $nombre 👋',
                            style: TmTheme.light.textTheme.headlineSmall?.copyWith(
                              color: TmColors.white,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        CircleAvatar(
                          radius: 20,
                          backgroundColor: TmColors.white.withValues(alpha: 0.25),
                          backgroundImage: auth.profile?.avatarUrl != null
                              ? NetworkImage(auth.profile!.avatarUrl!)
                              : null,
                          child: auth.profile?.avatarUrl == null
                              ? Text(
                                  iniciales,
                                  style: const TextStyle(
                                    color: TmColors.white,
                                    fontWeight: FontWeight.w700,
                                  ),
                                )
                              : null,
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Search bar — opens the full Search screen
                    GestureDetector(
                      onTap: () => Navigator.of(context)
                          .push(MaterialPageRoute(builder: (_) => const SearchScreen())),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        decoration: BoxDecoration(
                          color: TmColors.white,
                          borderRadius: BorderRadius.circular(TmRadius.full),
                          boxShadow: [TmShadows.floating],
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.search, color: TmColors.grey500, size: 20),
                            const SizedBox(width: 10),
                            Text(
                              'Buscar lugares en Guadalajara…',
                              style: TmTheme.light.textTheme.bodyMedium?.copyWith(
                                color: TmColors.grey500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLoadingView() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 44,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: 6,
              separatorBuilder: (context, index) => const SizedBox(width: 12),
              itemBuilder: (context, index) => ShimmerLoading(
                child: Container(
                  width: 80,
                  height: 36,
                  decoration: BoxDecoration(
                    color: TmColors.white,
                    borderRadius: BorderRadius.circular(TmRadius.full),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
          Text('Destacados', style: TmTheme.light.textTheme.headlineSmall),
          const SizedBox(height: 16),
          SizedBox(
            height: 200,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: 3,
              separatorBuilder: (context, index) => const SizedBox(width: 16),
              itemBuilder: (context, index) => const ShimmerCard(),
            ),
          ),
          const SizedBox(height: 32),
          Text('Cerca de ti', style: TmTheme.light.textTheme.headlineSmall),
          const SizedBox(height: 16),
          ...List.generate(
            3,
                (index) => ShimmerLoading(
              child: Container(
                height: 120,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: TmColors.white,
                  borderRadius: BorderRadius.circular(TmRadius.lg),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorView(HomeProvider provider) {
    return SizedBox(
      height: 400,
      child: ErrorView(
        error: provider.error!,
        onRetry: () => provider.refresh(),
      ),
    );
  }

  Widget _buildContent(HomeProvider provider) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (provider.isOffline) _buildOfflineBanner(provider),
          CategoryChipList(
            categories: provider.categories,
            selectedCategoryId: _selectedCategoryId,
            onCategorySelected: (categoryId) {
              setState(() => _selectedCategoryId = categoryId);
              if (categoryId != null) {
                provider.filterByCategory(categoryId);
              }
            },
          ),
          const SizedBox(height: 24),
          if (provider.featuredDestinations.isNotEmpty) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Lugares Destacados',
                  style: TmTheme.light.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 220,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: provider.featuredDestinations.length,
                separatorBuilder: (context, index) => const SizedBox(width: 16),
                itemBuilder: (context, index) {
                  final destination = provider.featuredDestinations[index];
                  return Stack(
                    children: [
                      TravelCard(
                        destination: destination,
                        onTap: () => _navigateToDetails(destination.id),
                      ),
                      if (destination.tag != null)
                        Positioned(
                          top: 44,
                          left: 12,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: TmColors.accent,
                              borderRadius: BorderRadius.circular(TmRadius.sm),
                            ),
                            child: Text(
                              destination.tag!,
                              style: const TextStyle(
                                color: TmColors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.3,
                              ),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
            const SizedBox(height: 32),
          ],

          // 📍 Nearby — real distance via the device's GPS.
          if (provider.nearbyDestinations.isNotEmpty) ...[
            Text(
              'Cerca de ti',
              style: TmTheme.light.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 16),
            ...provider.nearbyDestinations.map(
              (destination) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _NearbyTile(
                  destination: destination,
                  distanceKm: provider.distanceTo(destination.id),
                  onTap: () => _navigateToDetails(destination.id),
                ),
              ),
            ),
            const SizedBox(height: 32),
          ],

          Text(
            _selectedCategoryId != null && _selectedCategoryId != -1
                ? 'Resultados'
                : 'Todos los destinos',
            style: TmTheme.light.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 16),
          if (provider.destinations.isEmpty)
            const EmptyView(
              icon: Icons.search_off,
              title: 'No se encontraron destinos',
              subtitle: 'Intenta cambiar los filtros de búsqueda',
            )
          else
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: provider.destinations.length,
              itemBuilder: (context, index) {
                final destination = provider.destinations[index];
                return TravelListCard(
                  destination: destination,
                  onTap: () => _navigateToDetails(destination.id),
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _buildOfflineBanner(HomeProvider provider) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: TmColors.warning.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(TmRadius.md),
        border: Border.all(color: TmColors.warning.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          const Icon(Icons.wifi_off, color: TmColors.warning, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Sin conexión — mostrando destinos guardados',
              style: TmTheme.light.textTheme.bodySmall?.copyWith(
                color: TmColors.warning,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          TextButton(
            onPressed: () => provider.refresh(),
            child: const Text('Reintentar'),
          ),
        ],
      ),
    );
  }

  void _navigateToDetails(String destinationId) {
    DetailsScreen.show(context, destinationId);
  }
}

/// 📍 Horizontal "Nearby" tile with real distance calculated
/// via GPS (Haversine formula, see core/utils/distance.dart).
class _NearbyTile extends StatelessWidget {
  const _NearbyTile({
    required this.destination,
    required this.distanceKm,
    required this.onTap,
  });

  final dynamic destination;
  final double? distanceKm;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: TmColors.white,
          borderRadius: BorderRadius.circular(TmRadius.lg),
          boxShadow: [TmShadows.card],
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(TmRadius.md),
              child: Image.network(
                destination.imageUrl as String,
                width: 64,
                height: 64,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => Container(
                  width: 64,
                  height: 64,
                  color: TmColors.grey200,
                  child: const Icon(Icons.image_not_supported, color: TmColors.grey400),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    destination.name as String,
                    style: TmTheme.light.textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    destination.location as String,
                    style: TmTheme.light.textTheme.bodySmall?.copyWith(
                      color: TmColors.grey500,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      if (distanceKm != null) ...[
                        const Icon(Icons.location_on, size: 13, color: TmColors.primary),
                        const SizedBox(width: 2),
                        Text(
                          formatDistance(distanceKm!),
                          style: TmTheme.light.textTheme.labelSmall?.copyWith(
                            color: TmColors.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],
                      const Icon(Icons.star, size: 13, color: TmColors.accent),
                      const SizedBox(width: 2),
                      Text(
                        (destination.ratingAvg as double).toStringAsFixed(1),
                        style: TmTheme.light.textTheme.labelSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
