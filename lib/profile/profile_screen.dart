import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:provider/provider.dart';
import '../auth/auth_provider.dart';
import '../core/services/supabase_service.dart';
import '../core/theme/app_theme.dart';
import '../shared/models/review.dart';
import '../shared/models/destination.dart';
import '../shared/widgets/account_settings_sheet.dart';
import '../favorites/favorites_provider.dart';
import 'visits_provider.dart';
import '../destination/details_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  int _activeTab = 0;
  Future<List<Review>>? _reviewsFuture;

  void _loadReviews(String userId) {
    _reviewsFuture ??= SupabaseService.instance.fetchReviewsByUser(userId);
  }

  void _openSettingsMenu(BuildContext context) {
    final auth = context.read<AuthProvider>();
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => AccountSettingsSheet(auth: auth),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();

    if (authProvider.isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (authProvider.profile == null) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.person_off, size: 64, color: Colors.grey),
              const SizedBox(height: 16),
              const Text('No hay sesión activa'),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => Navigator.of(context).pushNamed('/login'),
                style: ElevatedButton.styleFrom(backgroundColor: TmColors.primary),
                child: const Text('Iniciar sesión', style: TextStyle(color: Colors.white)),
              ),
            ],
          ),
        ),
      );
    }

    final profile = authProvider.profile!;
    _loadReviews(profile.id);

    final iniciales = (profile.name ?? profile.email ?? 'U')
        .split(' ')
        .take(2)
        .map((e) => e.isNotEmpty ? e[0].toUpperCase() : '')
        .join();

    return Scaffold(
      backgroundColor: TmColors.background,
      body: SingleChildScrollView(
        child: Column(
          children: [
            // ── Encabezado ──
            Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [TmColors.primaryDark, TmColors.primary],
                ),
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(38),
                  bottomRight: Radius.circular(38),
                ),
              ),
              padding: const EdgeInsets.fromLTRB(22, 56, 22, 28),
              child: Column(
                children: [
                  // Settings button
                  Align(
                    alignment: Alignment.centerRight,
                    child: GestureDetector(
                      onTap: () => _openSettingsMenu(context),
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.settings_outlined, color: Colors.white, size: 17),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Avatar
                  Container(
                    width: 86,
                    height: 86,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: TmColors.accent,
                      border: Border.all(color: Colors.white.withValues(alpha: 0.28), width: 4),
                      image: profile.avatarUrl != null
                          ? DecorationImage(
                        image: NetworkImage(profile.avatarUrl!),
                        fit: BoxFit.cover,
                      )
                          : null,
                    ),
                    child: profile.avatarUrl == null
                        ? Center(
                      child: Text(
                        iniciales,
                        style: const TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.w700,
                          color: TmColors.primaryDark,
                        ),
                      ),
                    )
                        : null,
                  ),
                  const SizedBox(height: 10),

                  // Nombre
                  Text(
                    profile.name ?? profile.email.split('@')[0],
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 3),

                  // Bio ✅ desde BD
                  Text(
                    (profile.bio?.trim().isNotEmpty ?? false) ? profile.bio! : 'Sin biografía',
                    style: const TextStyle(fontSize: 13, color: Color(0x99FFFFFF)),
                  ),
                  const SizedBox(height: 4),

                  // Location ✅ from the DB
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text('📍', style: TextStyle(fontSize: 12)),
                      const SizedBox(width: 4),
                      Text(
                        (profile.location?.trim().isNotEmpty ?? false) ? profile.location! : 'Sin ubicación',
                        style: const TextStyle(fontSize: 12, color: TmColors.accent),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),

                  // Stats ✅ dynamic reviews
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.07),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        // Reviews — real count
                        FutureBuilder<List<Review>>(
                          future: _reviewsFuture,
                          builder: (context, snapshot) {
                            final count = snapshot.data?.length ?? 0;
                            final valor = snapshot.connectionState == ConnectionState.done
                                ? '$count'
                                : '...';
                            return _statItem(valor, 'Reseñas', false);
                          },
                        ),
                        Consumer<FavoritesProvider>(
                          builder: (context, favorites, child) =>
                              _statItem('${favorites.count}', 'Favoritos', true),
                        ),
                        Consumer<VisitsProvider>(
                          builder: (context, visits, child) =>
                              _statItem('${visits.count}', 'Visitas', true),
                        ),
                        // "Calificación": promedio de las calificaciones que
                        // ESTE usuario ha dado en sus propias reseñas — no
                        // hace falta una consulta nueva, ya tenemos sus
                        // reseñas cargadas en _reviewsFuture.
                        FutureBuilder<List<Review>>(
                          future: _reviewsFuture,
                          builder: (context, snapshot) {
                            final reviews = snapshot.data ?? [];
                            final valor = reviews.isEmpty
                                ? '—'
                                : (reviews.map((r) => r.rating).reduce((a, b) => a + b) /
                                        reviews.length)
                                    .toStringAsFixed(1);
                            return _statItem(valor, 'Calificación', true);
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // ── Body ──
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 18, 22, 40),
              child: Column(
                children: [
                  // Tabs
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.05),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    padding: const EdgeInsets.all(4),
                    child: Row(
                      children: [
                        _tabItem(0, 'Mis reseñas'),
                        _tabItem(1, 'Favoritos'),
                        _tabItem(2, 'Visitas'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),

                  if (_activeTab == 0)
                    FutureBuilder<List<Review>>(
                      future: _reviewsFuture,
                      builder: (context, snapshot) {
                        if (snapshot.connectionState == ConnectionState.waiting) {
                          return const Center(child: CircularProgressIndicator());
                        }
                        if (snapshot.hasError) {
                          return _emptyMessage('❌', 'Error al cargar reseñas', snapshot.error.toString());
                        }
                        final reviews = snapshot.data ?? [];
                        if (reviews.isEmpty) {
                          return _emptyMessage('⭐', 'Sin reseñas todavía', 'Tus reseñas aparecerán aquí');
                        }
                        return Column(
                          children: reviews.map((r) => _reviewTile(r)).toList(),
                        );
                      },
                    ),

                  if (_activeTab == 1)
                    Consumer<FavoritesProvider>(
                      builder: (context, favorites, child) {
                        if (favorites.isLoading) {
                          return const Center(child: CircularProgressIndicator());
                        }
                        if (favorites.favoriteDestinations.isEmpty) {
                          return _emptyMessage('❤️', 'Sin favoritos todavía',
                              'Guarda lugares que te gusten');
                        }
                        return Column(
                          children: favorites.favoriteDestinations
                              .map((d) => _destinationTile(context, d))
                              .toList(),
                        );
                      },
                    ),

                  if (_activeTab == 2)
                    Consumer<VisitsProvider>(
                      builder: (context, visits, child) {
                        if (visits.isLoading) {
                          return const Center(child: CircularProgressIndicator());
                        }
                        if (visits.visitedDestinations.isEmpty) {
                          return _emptyMessage('🗺️', 'Sin visitas registradas',
                              'Los lugares que abras aparecerán aquí');
                        }
                        return Column(
                          children: visits.visitedDestinations
                              .map((d) => _destinationTile(context, d))
                              .toList(),
                        );
                      },
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statItem(String value, String label, bool hasBorder) {
    return Expanded(
      child: Container(
        decoration: BoxDecoration(
          border: hasBorder
              ? const Border(left: BorderSide(color: Color(0x14FFFFFF), width: 1))
              : null,
        ),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
        child: Column(
          children: [
            Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Colors.white)),
            const SizedBox(height: 1),
            Text(label, style: const TextStyle(fontSize: 10, color: Color(0x73FFFFFF)), textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }

  Widget _tabItem(int index, String label) {
    final activa = _activeTab == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _activeTab = index),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: activa ? TmColors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: activa ? Colors.white : TmColors.grey500,
            ),
          ),
        ),
      ),
    );
  }

  Widget _reviewTile(Review review) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: TmColors.accent.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Center(child: Text('⭐', style: TextStyle(fontSize: 18))),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Show the destination name if available, otherwise the ID
                Text(
                  review.destinationName ?? review.destinationId,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF1C2E30)),
                ),
                const SizedBox(height: 1),
                Text(
                  '${'★' * review.rating}${'☆' * (5 - review.rating)} · ${_formatDate(review.createdAt)}',
                  style: const TextStyle(fontSize: 12, color: TmColors.grey500),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: TmColors.grey500),
        ],
      ),
    );
  }

  Widget _destinationTile(BuildContext context, Destination destination) {
    return GestureDetector(
      onTap: () => DetailsScreen.show(context, destination.id),
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 8,
                offset: const Offset(0, 2))
          ],
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: CachedNetworkImage(
                imageUrl: destination.imageUrl,
                width: 56,
                height: 56,
                fit: BoxFit.cover,
                placeholder: (context, url) => Container(
                  width: 56,
                  height: 56,
                  color: TmColors.grey200,
                ),
                errorWidget: (context, url, error) => Container(
                  width: 56,
                  height: 56,
                  color: TmColors.grey200,
                  child: const Icon(Icons.image_not_supported,
                      color: TmColors.grey400, size: 20),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    destination.name,
                    style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1C2E30)),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    destination.location,
                    style: const TextStyle(fontSize: 12, color: TmColors.grey500),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            IconButton(
              icon: const Icon(Icons.favorite, color: TmColors.primary, size: 20),
              onPressed: () => context
                  .read<FavoritesProvider>()
                  .toggleFavorite(destination.id),
            ),
          ],
        ),
      ),
    );
  }

  Widget _emptyMessage(String emoji, String titulo, String subtitulo) {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Column(
        children: [
          Text(emoji, style: const TextStyle(fontSize: 40)),
          const SizedBox(height: 12),
          Text(titulo, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Color(0xFF1C2E30))),
          const SizedBox(height: 4),
          Text(subtitulo, style: const TextStyle(fontSize: 13, color: TmColors.grey500), textAlign: TextAlign.center),
        ],
      ),
    );
  }

  String _formatDate(DateTime? date) {
    if (date == null) return '';
    final diff = DateTime.now().difference(date);
    if (diff.inDays == 0) return 'Hoy';
    if (diff.inDays == 1) return 'Ayer';
    if (diff.inDays < 7) return 'Hace ${diff.inDays} días';
    if (diff.inDays < 30) return 'Hace ${(diff.inDays / 7).round()} semanas';
    if (diff.inDays < 365) return 'Hace ${(diff.inDays / 30).round()} meses';
    return 'Hace ${(diff.inDays / 365).round()} años';
  }
}