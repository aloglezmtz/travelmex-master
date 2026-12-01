import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import '../auth/auth_provider.dart';
import 'details_provider.dart';
import '../shared/widgets/review_card.dart';
import '../shared/widgets/error_view.dart';
import '../reviews/reviews_provider.dart';
import '../shared/widgets/empty_view.dart';
import '../core/theme/app_theme.dart';
import '../shared/models/destination.dart';
import '../favorites/favorites_provider.dart';
import '../profile/visits_provider.dart';
/// 📋 DetailsScreen
/// Destination details shown as a bottom sheet overlay (drag handle +
/// ✕ close button), matching the "sheet-place" pattern of
/// appPresentacion.html — image, rating, description, reviews, and
/// the "Cómo llegar" button, all inside a sheet that slides up from
/// the bottom instead of a full-page navigation.
class DetailsScreen extends StatefulWidget {
  const DetailsScreen({super.key, this.scrollController});

  /// Provided by the DraggableScrollableSheet that hosts this screen,
  /// so dragging the sheet and scrolling its content are the same
  /// gesture (like the HTML's overlay). Null when used as a full page
  /// (kept for the named '/details' route, e.g. deep links).
  final ScrollController? scrollController;

  /// Opens the destination detail as a bottom sheet — the normal way
  /// to reach this screen from Home, Search, Map, and Profile.
  static Future<void> show(BuildContext context, String destinationId) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      routeSettings: RouteSettings(arguments: destinationId),
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.92,
        minChildSize: 0.5,
        maxChildSize: 0.98,
        expand: false,
        builder: (context, scrollController) =>
            DetailsScreen(scrollController: scrollController),
      ),
    );
  }

  @override
  State<DetailsScreen> createState() => _DetailsScreenState();
}

class _DetailsScreenState extends State<DetailsScreen> {
  late String _destinationId;
  bool _visitRecorded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _destinationId = ModalRoute.of(context)!.settings.arguments as String;
  }

  /// Registra la visita una sola vez, cuando el destino ya cargó y hay
  /// sesión activa. Con esto "Visitas" en el perfil deja de ser un
  /// número inventado y refleja los lugares que el usuario realmente
  /// abrió.
  void _maybeRecordVisit(DetailsProvider provider) {
    if (_visitRecorded || provider.destination == null) return;
    final auth = context.read<AuthProvider>();
    if (!auth.isAuthenticated) return;
    _visitRecorded = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<VisitsProvider>().recordVisit(_destinationId);
    });
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => DetailsProvider(_destinationId),
      child: Consumer<DetailsProvider>(
        builder: (context, provider, child) {
          _maybeRecordVisit(provider);
          return ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(TmRadius.xl)),
            child: Scaffold(
              backgroundColor: TmColors.white,
              body: provider.isLoading
                  ? _buildLoadingView()
                  : provider.error != null
                      ? _buildErrorView(provider)
                      : _buildContent(provider),
            ),
          );
        },
      ),
    );
  }

  Widget _buildLoadingView() {
    return const Center(
      child: CircularProgressIndicator(),
    );
  }

  Widget _buildErrorView(DetailsProvider provider) {
    return ErrorView(
      error: provider.error!,
      onRetry: () => provider.loadDestination(_destinationId),
    );
  }

  Widget _buildContent(DetailsProvider provider) {
    final destination = provider.destination!;
    final reviews = provider.reviews;

    return CustomScrollView(
      controller: widget.scrollController,
      slivers: [
        // Drag handle (solo visual, indica que se puede arrastrar la
        // hoja como en el prototipo).
        SliverToBoxAdapter(
          child: Center(
            child: Container(
              margin: const EdgeInsets.only(top: 10, bottom: 4),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: TmColors.grey200,
                borderRadius: BorderRadius.circular(TmRadius.full),
              ),
            ),
          ),
        ),

        // Hero Image with Close Button (✕)
        SliverAppBar(
          expandedHeight: 280,
          floating: false,
          pinned: true,
          backgroundColor: TmColors.white,
          automaticallyImplyLeading: false,
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 12, top: 4),
              child: IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: TmColors.white.withValues(alpha: 0.9),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.close,
                    color: TmColors.grey900,
                  ),
                ),
              ),
            ),
          ],
          flexibleSpace: FlexibleSpaceBar(
            background: Hero(
              tag: 'destination_image_${destination.id}',
              child: CachedNetworkImage(
                imageUrl: destination.imageUrl,
                fit: BoxFit.cover,
                placeholder: (context, url) => Container(
                  color: TmColors.grey200,
                  child: const Center(
                    child: CircularProgressIndicator(),
                  ),
                ),
                errorWidget: (context, url, error) => Container(
                  color: TmColors.grey200,
                  child: const Icon(
                    Icons.image_not_supported,
                    color: TmColors.grey400,
                    size: 64,
                  ),
                ),
              ),
            ),
          ),
        ),

        // Content
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Title and Rating
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        destination.name,
                        style: TmTheme.light.textTheme.displaySmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),

                    // Rating Badge
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: TmColors.accent,
                        borderRadius: BorderRadius.circular(TmRadius.full),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.star,
                            color: TmColors.white,
                            size: 16,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            destination.ratingAvg.toStringAsFixed(1),
                            style: TmTheme.light.textTheme.labelLarge?.copyWith(
                              color: TmColors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(width: 10),

                    // Favorite Button
                    _buildFavoriteButton(context, destination.id),
                  ],
                ),

                const SizedBox(height: 12),

                // Location
                Row(
                  children: [
                    const Icon(
                      Icons.location_on,
                      color: TmColors.grey500,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      destination.location,
                      style: TmTheme.light.textTheme.titleMedium?.copyWith(
                        color: TmColors.grey700,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // 3 etiquetas tipo píldora — categoría / tag editorial / precio,
                // igual que "🏛️ Historia · Patrimonio · Gratuito" del prototipo.
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (provider.categoryName != null)
                      _pillTag(provider.categoryName!),
                    if (destination.tag != null) _pillTag(destination.tag!),
                    _pillTag(destination.pricePerNight == 0 ? 'Gratuito' : 'De paga'),
                  ],
                ),

                const SizedBox(height: 24),

                // Description
                Text(
                  'Descripción',
                  style: TmTheme.light.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),

                const SizedBox(height: 12),

                Text(
                  destination.description,
                  style: TmTheme.light.textTheme.bodyLarge?.copyWith(
                    height: 1.6,
                  ),
                ),

                const SizedBox(height: 32),

                // Reviews Section
                Row(
                  children: [
                    Text(
                      'Reseñas',
                      style: TmTheme.light.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),

                    const Spacer(),

                    TextButton.icon(
                      onPressed: () => _showAddReviewDialog(context, provider),
                      icon: const Icon(
                        Icons.add,
                        color: TmColors.primary,
                      ),
                      label: Text(
                        'Agregar reseña',
                        style: TmTheme.light.textTheme.labelLarge?.copyWith(
                          color: TmColors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                if (reviews.isEmpty)
                  const EmptyView(
                    icon: Icons.rate_review,
                    title: 'Sin reseñas aún',
                    subtitle: 'Sé el primero en compartir tu experiencia',
                  )
                else
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: reviews.length,
                    itemBuilder: (context, index) {
                      return ReviewCard(review: reviews[index]);
                    },
                  ),

                const SizedBox(height: 32),

                // Get directions (opens Google Maps with real directions)
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () => _openDirections(context, destination),
                    icon: const Icon(Icons.directions),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: TmColors.primary,
                      foregroundColor: TmColors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(TmRadius.lg),
                      ),
                    ),
                    label: Text(
                      'Cómo llegar',
                      style: TmTheme.light.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _pillTag(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: TmColors.grey100,
        borderRadius: BorderRadius.circular(TmRadius.full),
      ),
      child: Text(
        label,
        style: TmTheme.light.textTheme.labelMedium?.copyWith(
          color: TmColors.grey700,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildFavoriteButton(BuildContext context, String destinationId) {
    return Consumer<FavoritesProvider>(
      builder: (context, favorites, child) {
        final isFav = favorites.isFavorite(destinationId);
        return GestureDetector(
          onTap: () {
            final auth = context.read<AuthProvider>();
            if (!auth.isAuthenticated) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Inicia sesión para guardar favoritos'),
                ),
              );
              return;
            }
            context.read<FavoritesProvider>().toggleFavorite(destinationId);
          },
          child: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: TmColors.grey100,
              shape: BoxShape.circle,
            ),
            child: Icon(
              isFav ? Icons.favorite : Icons.favorite_border,
              color: isFav ? TmColors.primary : TmColors.grey600,
              size: 20,
            ),
          ),
        );
      },
    );
  }

  void _showAddReviewDialog(BuildContext context, DetailsProvider provider) {
    int selectedRating = 5;
    final commentController = TextEditingController();
    XFile? pickedImage;
    Uint8List? pickedImageBytes;
    bool isSubmitting = false;

    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) {
          Future<void> pickImage() async {
            final picker = ImagePicker();
            final file = await picker.pickImage(
              source: ImageSource.gallery,
              maxWidth: 1200,
              imageQuality: 80,
            );
            if (file == null) return;
            final bytes = await file.readAsBytes();
            setDialogState(() {
              pickedImage = file;
              pickedImageBytes = bytes;
            });
          }

          return AlertDialog(
            title: const Text('Agregar Reseña'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Rating Selector
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(5, (index) {
                      return IconButton(
                        onPressed: () =>
                            setDialogState(() => selectedRating = index + 1),
                        icon: Icon(
                          index < selectedRating ? Icons.star : Icons.star_border,
                          color: TmColors.accent,
                          size: 32,
                        ),
                      );
                    }),
                  ),

                  const SizedBox(height: 16),

                  // Comment Field
                  TextField(
                    controller: commentController,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      hintText: 'Comparte tu experiencia...',
                      border: OutlineInputBorder(),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Photo Picker
                  if (pickedImageBytes != null)
                    Stack(
                      alignment: Alignment.topRight,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(TmRadius.md),
                          child: Image.memory(
                            pickedImageBytes!,
                            height: 140,
                            width: double.infinity,
                            fit: BoxFit.cover,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, color: TmColors.white),
                          style: IconButton.styleFrom(
                            backgroundColor: Colors.black45,
                          ),
                          onPressed: () => setDialogState(() {
                            pickedImage = null;
                            pickedImageBytes = null;
                          }),
                        ),
                      ],
                    )
                  else
                    OutlinedButton.icon(
                      onPressed: pickImage,
                      icon: const Icon(Icons.add_a_photo_outlined),
                      label: const Text('Agregar foto (opcional)'),
                    ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('Cancelar'),
              ),
              ElevatedButton(
                onPressed: isSubmitting
                    ? null
                    : () async {
                        final authProvider = context.read<AuthProvider>();

                        if (!authProvider.isAuthenticated) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                                content: Text(
                                    'Debes iniciar sesión para dejar una reseña.')),
                          );
                          return;
                        }

                        if (commentController.text.isEmpty) return;

                        setDialogState(() => isSubmitting = true);

                        final success = await provider.addReview(
                          userId: authProvider.profile!.id,
                          comment: commentController.text,
                          rating: selectedRating,
                          imageBytes: pickedImageBytes,
                          imageExtension:
                              pickedImage?.name.split('.').last ?? 'jpg',
                        );

                        if (!dialogContext.mounted) return;
                        setDialogState(() => isSubmitting = false);

                        if (success && context.mounted) {
                          Navigator.of(dialogContext).pop();
                          context.read<ReviewsProvider>().refresh();
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                                content: Text('Reseña agregada exitosamente')),
                          );
                        } else if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                                content: Text(
                                    provider.submitError ?? 'Error al publicar la reseña')),
                          );
                        }
                      },
                child: isSubmitting
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Publicar'),
              ),
            ],
          );
        },
      ),
    );
  }

  /// 🗺️ Opens Google Maps (app or browser) with real directions to
  /// the destination's coordinates. Requires the url_launcher package.
  Future<void> _openDirections(
      BuildContext context, Destination destination) async {
    final uri = Uri.parse(
      'https://www.google.com/maps/dir/?api=1'
      '&destination=${destination.latitude},${destination.longitude}',
    );

    final launched = await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
    );

    if (!launched && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No se pudo abrir Google Maps en este dispositivo'),
        ),
      );
    }
  }
}