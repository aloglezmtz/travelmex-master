import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../auth/auth_provider.dart';
import '../core/services/supabase_service.dart';
import '../core/theme/app_theme.dart';

/// Editar perfil: foto, nombre, biografía y ubicación.
class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  late final TextEditingController _name;
  late final TextEditingController _bio;
  late final TextEditingController _location;
  Uint8List? _pickedBytes;
  String _pickedExt = 'jpg';
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final p = context.read<AuthProvider>().profile;
    _name = TextEditingController(text: p?.name ?? '');
    _bio = TextEditingController(text: p?.bio ?? '');
    _location = TextEditingController(text: p?.location ?? '');
  }

  @override
  void dispose() {
    _name.dispose();
    _bio.dispose();
    _location.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 800,
        imageQuality: 80,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      final name = file.name;
      setState(() {
        _pickedBytes = bytes;
        _pickedExt = name.contains('.') ? name.split('.').last.toLowerCase() : 'jpg';
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo abrir la galería.')),
      );
    }
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    final messenger = ScaffoldMessenger.of(context);
    if (name.isEmpty) {
      messenger.showSnackBar(
        const SnackBar(content: Text('El nombre no puede estar vacío.')),
      );
      return;
    }
    final auth = context.read<AuthProvider>();
    final navigator = Navigator.of(context);
    if (auth.userId == null) return;

    setState(() => _saving = true);
    try {
      String? avatarUrl;
      if (_pickedBytes != null) {
        avatarUrl = await SupabaseService.instance.uploadAvatar(
          userId: auth.userId!,
          bytes: _pickedBytes!,
          extension: _pickedExt,
        );
      }
      final ok = await auth.updateProfile(
        name: name,
        bio: _bio.text.trim(),
        location: _location.text.trim(),
        avatarUrl: avatarUrl,
      );
      if (!mounted) return;
      if (ok) {
        messenger.showSnackBar(
          const SnackBar(content: Text('Perfil actualizado')),
        );
        navigator.pop();
      } else {
        messenger.showSnackBar(
          SnackBar(content: Text(auth.error ?? 'No se pudo guardar el perfil.')),
        );
      }
    } catch (_) {
      if (!mounted) return;
      messenger.showSnackBar(
        const SnackBar(
          content: Text('No se pudo subir la foto. Revisa tu internet e intenta de nuevo.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<AuthProvider>().profile;
    final currentAvatar = profile?.avatarUrl;
    final initial = (profile?.name?.isNotEmpty ?? false)
        ? profile!.name![0].toUpperCase()
        : '?';

    ImageProvider? avatarImage;
    if (_pickedBytes != null) {
      avatarImage = MemoryImage(_pickedBytes!);
    } else if (currentAvatar != null && currentAvatar.isNotEmpty) {
      avatarImage = NetworkImage(currentAvatar);
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Editar perfil')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Center(
              child: GestureDetector(
                onTap: _saving ? null : _pickImage,
                child: Stack(
                  children: [
                    CircleAvatar(
                      radius: 52,
                      backgroundColor: TmColors.accent,
                      backgroundImage: avatarImage,
                      child: avatarImage == null
                          ? Text(
                              initial,
                              style: const TextStyle(
                                fontSize: 36,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            )
                          : null,
                    ),
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: CircleAvatar(
                        radius: 17,
                        backgroundColor: TmColors.primary,
                        child: const Icon(Icons.camera_alt,
                            size: 17, color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            const Center(
              child: Text('Toca la foto para cambiarla',
                  style: TextStyle(fontSize: 12, color: TmColors.grey600)),
            ),
            const SizedBox(height: 24),
            TextField(
              controller: _name,
              maxLength: 40,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Nombre',
                prefixIcon: Icon(Icons.person_outline),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _bio,
              maxLength: 160,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Biografía',
                alignLabelWithHint: true,
                prefixIcon: Icon(Icons.edit_note),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _location,
              maxLength: 60,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Ubicación',
                hintText: 'Ej. Guadalajara, Jalisco',
                prefixIcon: Icon(Icons.place_outlined),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 50,
              child: ElevatedButton(
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                            strokeWidth: 2.5, color: Colors.white),
                      )
                    : const Text('Guardar cambios'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
