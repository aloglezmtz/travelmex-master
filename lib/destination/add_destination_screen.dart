import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import '../auth/auth_provider.dart';
import '../core/services/supabase_service.dart';
import '../core/services/location_service.dart';
import '../core/theme/app_theme.dart';
import '../shared/models/category.dart' as tm;

/// ➕ AddDestinationScreen
/// Permite a cualquier usuario autenticado dar de alta un lugar nuevo
/// sin tocar SQL a mano — cierra la brecha de "destinos que podamos
/// ingresar" señalada en la auditoría. Requiere
/// sql/migration_agregar_destinos.sql aplicada.
class AddDestinationScreen extends StatefulWidget {
  const AddDestinationScreen({super.key});

  @override
  State<AddDestinationScreen> createState() => _AddDestinationScreenState();
}

class _AddDestinationScreenState extends State<AddDestinationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _locationController = TextEditingController();
  final _priceController = TextEditingController(text: '0');

  final SupabaseService _service = SupabaseService.instance;
  final LocationService _locationService = LocationService.instance;

  List<tm.Category> _categories = [];
  int? _selectedCategoryId;
  bool _isFree = true;
  double? _latitude;
  double? _longitude;
  XFile? _pickedImage;
  Uint8List? _pickedImageBytes;
  bool _isLoadingCategories = true;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _locationController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  Future<void> _loadCategories() async {
    try {
      _categories = await _service.fetchCategories();
    } catch (_) {
      // Si falla, el dropdown queda vacío — el usuario ve el error al
      // intentar publicar (validación del formulario).
    } finally {
      if (mounted) setState(() => _isLoadingCategories = false);
    }
  }

  Future<void> _useMyLocation() async {
    final (lat, lng) = await _locationService.getCurrentLatLng();
    setState(() {
      _latitude = lat;
      _longitude = lng;
    });
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ubicación actual capturada')),
      );
    }
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final file = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1200,
      imageQuality: 80,
    );
    if (file == null) return;
    final bytes = await file.readAsBytes();
    setState(() {
      _pickedImage = file;
      _pickedImageBytes = bytes;
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedCategoryId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Selecciona una categoría')),
      );
      return;
    }
    if (_latitude == null || _longitude == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Captura la ubicación con el botón "Usar mi ubicación"'),
        ),
      );
      return;
    }
    if (_pickedImageBytes == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Agrega una foto del lugar')),
      );
      return;
    }

    final auth = context.read<AuthProvider>();
    if (!auth.isAuthenticated) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Debes iniciar sesión para agregar un destino')),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    try {
      final imageUrl = await _service.uploadDestinationImage(
        userId: auth.profile!.id,
        bytes: _pickedImageBytes!,
        extension: _pickedImage?.name.split('.').last ?? 'jpg',
      );

      await _service.addDestination(
        name: _nameController.text.trim(),
        description: _descriptionController.text.trim(),
        location: _locationController.text.trim(),
        categoryId: _selectedCategoryId!,
        latitude: _latitude!,
        longitude: _longitude!,
        imageUrl: imageUrl,
        price: _isFree ? 0 : (double.tryParse(_priceController.text) ?? 0),
        createdByUserId: auth.profile!.id,
      );

      if (!mounted) return;
      navigator.pop(true); // true = se agregó correctamente
      messenger.showSnackBar(
        const SnackBar(content: Text('¡Destino agregado! Ya aparece en el mapa y el feed.')),
      );
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text('Error al agregar el destino: $e')),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Agregar destino')),
      body: _isLoadingCategories
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  // Foto
                  GestureDetector(
                    onTap: _pickImage,
                    child: Container(
                      height: 160,
                      decoration: BoxDecoration(
                        color: TmColors.grey100,
                        borderRadius: BorderRadius.circular(TmRadius.lg),
                      ),
                      child: _pickedImageBytes != null
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(TmRadius.lg),
                              child: Image.memory(_pickedImageBytes!, fit: BoxFit.cover, width: double.infinity),
                            )
                          : const Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.add_a_photo_outlined, color: TmColors.grey500, size: 32),
                                  SizedBox(height: 8),
                                  Text('Agregar foto', style: TextStyle(color: TmColors.grey500)),
                                ],
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  TextFormField(
                    controller: _nameController,
                    decoration: const InputDecoration(labelText: 'Nombre del lugar'),
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Requerido' : null,
                  ),
                  const SizedBox(height: 16),

                  TextFormField(
                    controller: _descriptionController,
                    decoration: const InputDecoration(labelText: 'Descripción'),
                    maxLines: 4,
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Requerido' : null,
                  ),
                  const SizedBox(height: 16),

                  TextFormField(
                    controller: _locationController,
                    decoration: const InputDecoration(labelText: 'Ubicación (ej. "Centro Histórico, Guadalajara")'),
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Requerido' : null,
                  ),
                  const SizedBox(height: 16),

                  DropdownButtonFormField<int>(
                    value: _selectedCategoryId,
                    decoration: const InputDecoration(labelText: 'Categoría'),
                    items: _categories
                        .map((c) => DropdownMenuItem(value: c.id, child: Text(c.name)))
                        .toList(),
                    onChanged: (v) => setState(() => _selectedCategoryId = v),
                  ),
                  const SizedBox(height: 16),

                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Entrada gratuita'),
                    value: _isFree,
                    onChanged: (v) => setState(() => _isFree = v),
                  ),
                  if (!_isFree)
                    TextFormField(
                      controller: _priceController,
                      decoration: const InputDecoration(labelText: 'Precio de entrada (MXN)'),
                      keyboardType: TextInputType.number,
                    ),
                  const SizedBox(height: 16),

                  OutlinedButton.icon(
                    onPressed: _useMyLocation,
                    icon: const Icon(Icons.my_location),
                    label: Text(
                      _latitude == null
                          ? 'Usar mi ubicación actual'
                          : 'Ubicación capturada ✓ (${_latitude!.toStringAsFixed(4)}, ${_longitude!.toStringAsFixed(4)})',
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Párate en el lugar (o cerca) antes de tocar el botón — así '
                    'la ubicación queda exacta para el mapa y "Cerca de ti".',
                    style: TmTheme.light.textTheme.bodySmall?.copyWith(color: TmColors.grey500),
                  ),
                  const SizedBox(height: 28),

                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _isSubmitting ? null : _submit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: TmColors.primary,
                        foregroundColor: TmColors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      child: _isSubmitting
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(strokeWidth: 2, color: TmColors.white),
                            )
                          : const Text('Publicar destino'),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
