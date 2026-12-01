import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../shared/models/destination.dart';
import '../shared/models/category.dart' as tm;
import '../core/services/supabase_service.dart';
import '../core/services/location_service.dart';
import '../core/utils/distance.dart';
import '../core/theme/app_theme.dart';
import '../destination/details_screen.dart';
import '../destination/add_destination_screen.dart';
import '../shared/widgets/map_bottom_sheet.dart';
import '../shared/widgets/error_view.dart';

/// 🗺️ MapScreen
/// Real Google Maps view with search, category filter, "my location",
/// and a "Lugares destacados cerca" bottom sheet — matching the layout
/// of the "s-location" screen in appPresentacion.html (that prototype
/// uses a hand-drawn fake map; this one uses real Google Maps data,
/// which is strictly more useful for a production app).
class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final SupabaseService _service = SupabaseService.instance;
  final LocationService _locationService = LocationService.instance;
  final TextEditingController _searchController = TextEditingController();

  List<Destination> _allDestinations = [];
  List<tm.Category> _categories = [];
  final Map<String, double> _distanceByDestinationId = {};

  int? _selectedCategoryId; // null = "Todos"
  String _searchQuery = '';

  bool _isLoading = true;
  String? _error;
  GoogleMapController? _mapController;
  // Punto azul de "tu ubicación": se activa solo cuando ya hay permiso
  // (si se activa antes, Android lo ignora y nunca aparece).
  bool _locationReady = false;

  // Center of Guadalajara, Jalisco.
  static const CameraPosition _initialCamera = CameraPosition(
    target: LatLng(20.6767, -103.3475),
    zoom: 12.5,
  );

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final results = await Future.wait([
        _service.fetchDestinations(),
        _service.fetchCategories(),
      ]);
      _allDestinations = results[0] as List<Destination>;
      _categories = results[1] as List<tm.Category>;
    } catch (e) {
      _error = e.toString();
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
    // El mapa ya se muestra; las distancias se calculan sin bloquearlo
    // (el GPS puede tardar o pedir permiso).
    if (_error == null) _computeDistances();
  }

  Future<void> _computeDistances() async {
    final (lat, lng) = await _locationService.getCurrentLatLng();
    final granted = await _locationService.isPermissionGranted();
    if (!mounted) return;
    setState(() {
      _locationReady = granted;
      for (final d in _allDestinations) {
        _distanceByDestinationId[d.id] = distanceKm(
          lat1: lat,
          lon1: lng,
          lat2: d.latitude,
          lon2: d.longitude,
        );
      }
    });
  }

  /// Destinos visibles según el filtro de categoría y el texto de
  /// búsqueda activos — se usa tanto para los marcadores del mapa como
  /// para la hoja de "Lugares destacados cerca".
  List<Destination> get _visibleDestinations {
    return _allDestinations.where((d) {
      final matchesCategory =
          _selectedCategoryId == null || d.categoryId == _selectedCategoryId;
      final matchesSearch = _searchQuery.isEmpty ||
          d.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          d.location.toLowerCase().contains(_searchQuery.toLowerCase());
      return matchesCategory && matchesSearch;
    }).toList();
  }

  /// Los 6 destinos visibles más cercanos, ordenados por distancia real.
  List<Destination> get _nearbyDestinations {
    final list = [..._visibleDestinations];
    list.sort((a, b) =>
        (_distanceByDestinationId[a.id] ?? double.infinity)
            .compareTo(_distanceByDestinationId[b.id] ?? double.infinity));
    return list.take(6).toList();
  }

  Set<Marker> get _markers {
    return _visibleDestinations.map((destination) {
      return Marker(
        markerId: MarkerId(destination.id),
        position: LatLng(destination.latitude, destination.longitude),
        infoWindow: InfoWindow(
          title: destination.name,
          snippet: destination.location,
          onTap: () => _showDestinationBottomSheet(destination),
        ),
        onTap: () => _showDestinationBottomSheet(destination),
      );
    }).toSet();
  }

  void _showDestinationBottomSheet(Destination destination) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.4,
        minChildSize: 0.3,
        maxChildSize: 0.8,
        builder: (context, scrollController) => MapBottomSheet(
          destination: destination,
          onViewDetails: () {
            Navigator.of(context).pop();
            DetailsScreen.show(context, destination.id);
          },
        ),
      ),
    );
  }

  Future<void> _goToDestination(Destination destination) async {
    _mapController?.animateCamera(
      CameraUpdate.newLatLngZoom(
        LatLng(destination.latitude, destination.longitude),
        15,
      ),
    );
    _showDestinationBottomSheet(destination);
  }

  Future<void> _goToMyLocation() async {
    final (lat, lng) = await _locationService.getCurrentLatLng();
    final granted = await _locationService.isPermissionGranted();
    if (!mounted) return;
    if (!granted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              'Activa el GPS y el permiso de ubicación de la app para verte en el mapa.'),
        ),
      );
      return;
    }
    setState(() => _locationReady = true);
    _mapController?.animateCamera(
      CameraUpdate.newLatLngZoom(LatLng(lat, lng), 15),
    );
  }

  void _openFilterSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => _CategoryFilterSheet(
        categories: _categories,
        selectedCategoryId: _selectedCategoryId,
        onSelected: (id) {
          setState(() => _selectedCategoryId = id);
          Navigator.of(context).pop();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? ErrorView(error: _error!, onRetry: _loadData)
              : Stack(
                  children: [
                    GoogleMap(
                      initialCameraPosition: _initialCamera,
                      markers: _markers,
                      myLocationEnabled: _locationReady,
                      myLocationButtonEnabled: false,
                      zoomControlsEnabled: false,
                      onMapCreated: (controller) => _mapController = controller,
                    ),

                    // Barra de búsqueda + botón de filtro, superpuestos
                    // sobre el mapa (igual que appPresentacion.html).
                    Positioned(
                      top: 12,
                      left: 16,
                      right: 16,
                      child: SafeArea(
                        bottom: false,
                        child: Row(
                          children: [
                            Expanded(
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 16),
                                decoration: BoxDecoration(
                                  color: TmColors.white,
                                  borderRadius: BorderRadius.circular(TmRadius.full),
                                  boxShadow: [TmShadows.floating],
                                ),
                                child: TextField(
                                  controller: _searchController,
                                  onChanged: (value) => setState(() => _searchQuery = value),
                                  decoration: const InputDecoration(
                                    border: InputBorder.none,
                                    hintText: 'Buscar en Guadalajara…',
                                    prefixIcon: Icon(Icons.search, color: TmColors.grey500),
                                    isDense: true,
                                    contentPadding: EdgeInsets.symmetric(vertical: 14),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            _RoundIconButton(
                              icon: Icons.tune,
                              badge: _selectedCategoryId != null,
                              onTap: _openFilterSheet,
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Botón "mi ubicación"
                    Positioned(
                      right: 16,
                      bottom: 280,
                      child: _RoundIconButton(
                        icon: Icons.my_location,
                        onTap: _goToMyLocation,
                      ),
                    ),

                    // Botón "agregar destino"
                    Positioned(
                      right: 16,
                      bottom: 220,
                      child: _RoundIconButton(
                        icon: Icons.add_location_alt_outlined,
                        onTap: () async {
                          final added = await Navigator.of(context).push<bool>(
                            MaterialPageRoute(builder: (_) => const AddDestinationScreen()),
                          );
                          if (added == true) _loadData();
                        },
                      ),
                    ),

                    // Hoja inferior: "Lugares destacados cerca"
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: _NearbySheet(
                        destinations: _nearbyDestinations,
                        distanceByDestinationId: _distanceByDestinationId,
                        onTap: _goToDestination,
                      ),
                    ),
                  ],
                ),
    );
  }
}

class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({
    required this.icon,
    required this.onTap,
    this.badge = false,
  });

  final IconData icon;
  final VoidCallback onTap;
  final bool badge;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: TmColors.white,
              shape: BoxShape.circle,
              boxShadow: [TmShadows.floating],
            ),
            child: Icon(icon, color: TmColors.grey700),
          ),
          if (badge)
            Positioned(
              top: -2,
              right: -2,
              child: Container(
                width: 12,
                height: 12,
                decoration: const BoxDecoration(
                  color: TmColors.primary,
                  shape: BoxShape.circle,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _CategoryFilterSheet extends StatelessWidget {
  const _CategoryFilterSheet({
    required this.categories,
    required this.selectedCategoryId,
    required this.onSelected,
  });

  final List<tm.Category> categories;
  final int? selectedCategoryId;
  final ValueChanged<int?> onSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
      decoration: const BoxDecoration(
        color: TmColors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: TmColors.grey200,
                borderRadius: BorderRadius.circular(TmRadius.full),
              ),
            ),
          ),
          Text('Filtrar por categoría',
              style: TmTheme.light.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _chip(context, null, 'Todos'),
              ...categories.map((c) => _chip(context, c.id, c.name)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _chip(BuildContext context, int? id, String label) {
    final isSelected = selectedCategoryId == id;
    return GestureDetector(
      onTap: () => onSelected(id),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? TmColors.primary : TmColors.grey100,
          borderRadius: BorderRadius.circular(TmRadius.full),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? TmColors.white : TmColors.grey700,
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
      ),
    );
  }
}

class _NearbySheet extends StatelessWidget {
  const _NearbySheet({
    required this.destinations,
    required this.distanceByDestinationId,
    required this.onTap,
  });

  final List<Destination> destinations;
  final Map<String, double> distanceByDestinationId;
  final ValueChanged<Destination> onTap;

  @override
  Widget build(BuildContext context) {
    if (destinations.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      padding: const EdgeInsets.only(top: 14),
      decoration: const BoxDecoration(
        color: TmColors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 12)],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                'Lugares destacados cerca',
                style: TmTheme.light.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 96,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                scrollDirection: Axis.horizontal,
                itemCount: destinations.length,
                separatorBuilder: (context, index) => const SizedBox(width: 12),
                itemBuilder: (context, index) {
                  final d = destinations[index];
                  final dist = distanceByDestinationId[d.id];
                  return GestureDetector(
                    onTap: () => onTap(d),
                    child: Container(
                      width: 130,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: TmColors.grey50,
                        borderRadius: BorderRadius.circular(TmRadius.md),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            d.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              if (dist != null) ...[
                                Text(formatDistance(dist),
                                    style: const TextStyle(fontSize: 11, color: TmColors.grey500)),
                                const Text(' · ', style: TextStyle(fontSize: 11, color: TmColors.grey500)),
                              ],
                              const Icon(Icons.star, size: 11, color: TmColors.accent),
                              Text(' ${d.ratingAvg.toStringAsFixed(1)}',
                                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
