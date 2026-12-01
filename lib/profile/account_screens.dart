import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:provider/provider.dart';
import '../auth/auth_provider.dart';
import '../core/theme/app_theme.dart';

// ---------------------------------------------------------------------
// Notificaciones: preferencias guardadas en el dispositivo (Hive).
// ---------------------------------------------------------------------
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  static const _boxName = 'travelmex_settings';
  static const Map<String, String> _options = {
    'notif_new_places': 'Lugares nuevos en Guadalajara',
    'notif_review_activity': 'Actividad en mis reseñas',
    'notif_recommendations': 'Recomendaciones para ti',
  };
  final Map<String, bool> _values = {};
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final box = await Hive.openBox(_boxName);
    if (!mounted) return;
    setState(() {
      for (final k in _options.keys) {
        _values[k] = (box.get(k, defaultValue: true) as bool?) ?? true;
      }
      _loaded = true;
    });
  }

  Future<void> _set(String key, bool value) async {
    setState(() => _values[key] = value);
    final box = await Hive.openBox(_boxName);
    await box.put(key, value);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Notificaciones')),
      body: !_loaded
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.symmetric(vertical: 8),
              children: [
                for (final e in _options.entries)
                  SwitchListTile(
                    title: Text(e.value),
                    value: _values[e.key] ?? true,
                    activeColor: TmColors.primary,
                    onChanged: (v) => _set(e.key, v),
                  ),
                const Padding(
                  padding: EdgeInsets.fromLTRB(20, 16, 20, 8),
                  child: Text(
                    'Tus preferencias se guardan en este dispositivo. '
                    'Las notificaciones push se activarán en una versión futura.',
                    style: TextStyle(fontSize: 12, color: TmColors.grey600),
                  ),
                ),
              ],
            ),
    );
  }
}

// ---------------------------------------------------------------------
// Privacidad y seguridad: cambiar contraseña y cerrar todas las sesiones.
// ---------------------------------------------------------------------
class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

  Future<void> _changePassword(BuildContext context) async {
    final auth = context.read<AuthProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final newPass = TextEditingController();
    final confirm = TextEditingController();
    String? dialogError;

    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('Cambiar contraseña'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: newPass,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Nueva contraseña'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: confirm,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Repite la contraseña'),
              ),
              if (dialogError != null)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(dialogError!,
                      style: const TextStyle(color: TmColors.error, fontSize: 12)),
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancelar'),
            ),
            TextButton(
              onPressed: () {
                if (newPass.text.length < 6) {
                  setLocal(() => dialogError = 'Mínimo 6 caracteres.');
                } else if (newPass.text != confirm.text) {
                  setLocal(() => dialogError = 'Las contraseñas no coinciden.');
                } else {
                  Navigator.pop(dialogContext, true);
                }
              },
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );

    final password = newPass.text;
    newPass.dispose();
    confirm.dispose();
    if (ok != true) return;

    final success = await auth.changePassword(password);
    messenger.showSnackBar(SnackBar(
      content: Text(success
          ? 'Contraseña actualizada'
          : (auth.error ?? 'No se pudo cambiar la contraseña.')),
    ));
  }

  Future<void> _signOutEverywhere(BuildContext context) async {
    final auth = context.read<AuthProvider>();
    final navigator = Navigator.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Cerrar sesión en todos los dispositivos'),
        content: const Text(
            'Se cerrará tu sesión en este y en cualquier otro dispositivo.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Cerrar sesiones'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await auth.signOutEverywhere();
    navigator.popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final email = context.watch<AuthProvider>().profile?.email ?? '';
    return Scaffold(
      appBar: AppBar(title: const Text('Privacidad y seguridad')),
      body: ListView(
        children: [
          ListTile(
            leading: const Icon(Icons.mail_outline),
            title: const Text('Correo de la cuenta'),
            subtitle: Text(email),
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.lock_outline),
            title: const Text('Cambiar contraseña'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _changePassword(context),
          ),
          ListTile(
            leading: const Icon(Icons.devices_other),
            title: const Text('Cerrar sesión en todos los dispositivos'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _signOutEverywhere(context),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------
// Idioma: por ahora solo Español (México).
// ---------------------------------------------------------------------
class LanguageScreen extends StatelessWidget {
  const LanguageScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Idioma')),
      body: ListView(
        children: const [
          ListTile(
            title: Text('Español (México)'),
            trailing: Icon(Icons.check, color: TmColors.primary),
          ),
          ListTile(
            enabled: false,
            title: Text('English'),
            subtitle: Text('Próximamente'),
          ),
        ],
      ),
    );
  }
}
