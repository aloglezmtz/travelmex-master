import 'package:flutter/material.dart';
import '../../auth/auth_provider.dart';
import '../../profile/edit_profile_screen.dart';
import '../../profile/account_screens.dart';

class AccountSettingsSheet extends StatelessWidget {
  final AuthProvider auth;
  const AccountSettingsSheet({super.key, required this.auth});

  /// Cierra la hoja y abre la pantalla elegida.
  void _go(BuildContext context, Widget screen) {
    final nav = Navigator.of(context);
    nav.pop();
    nav.push(MaterialPageRoute(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle
          Container(
            width: 40, height: 4,
            margin: const EdgeInsets.only(top: 14, bottom: 4),
            decoration: BoxDecoration(
              color: const Color(0xFFD4E8CE),
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          // Title
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
            child: Row(
              children: [
                const Text(
                  'Mi cuenta',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFF1C2E30)),
                ),
                const Spacer(),
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    width: 30, height: 30,
                    decoration: BoxDecoration(
                      color: const Color(0xFFEEF5E8),
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: const Icon(Icons.close, size: 14, color: Color(0xFFF5C554)),
                  ),
                ),
              ],
            ),
          ),

          // Items
          _itemMenu(
            context,
            emoji: '👤',
            color: const Color(0x1F35858E),
            titulo: 'Editar perfil',
            subtitulo: 'Foto, nombre, biografía',
            onTap: () => _go(context, const EditProfileScreen()),
          ),
          _itemMenu(
            context,
            emoji: '🔔',
            color: const Color(0x267DA78C),
            titulo: 'Notificaciones',
            subtitulo: 'Alertas y avisos',
            onTap: () => _go(context, const NotificationsScreen()),
          ),
          _itemMenu(
            context,
            emoji: '🔒',
            color: const Color(0x4DC2D099),
            titulo: 'Privacidad y seguridad',
            subtitulo: 'Contraseña, sesiones activas',
            onTap: () => _go(context, const PrivacyScreen()),
          ),
          _itemMenu(
            context,
            emoji: '🌐',
            color: const Color(0x1F35858E),
            titulo: 'Idioma',
            subtitulo: 'Español (México)',
            onTap: () => _go(context, const LanguageScreen()),
          ),

          const Divider(height: 1, indent: 22, endIndent: 22),

          // Sign out — WORKS
          _itemMenu(
            context,
            emoji: '🚪',
            color: const Color(0x1AE53E3E),
            titulo: 'Cerrar sesión',
            subtitulo: 'Salir de tu cuenta',
            tituloColor: const Color(0xFF975BB0),
            onTap: () async {
              Navigator.pop(context);
              // No navegamos a mano: AuthGate escucha a AuthProvider y
              // muestra LoginScreen solo al cerrar sesión. Un
              // pushReplacementNamed('/login') aquí reemplazaba AuthGate
              // por un LoginScreen suelto, y al volver a entrar nada
              // cambiaba de pantalla.
              await auth.signOut();
            },
          ),

          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _itemMenu(
      BuildContext context, {
        required String emoji,
        required Color color,
        required String titulo,
        required String subtitulo,
        required VoidCallback onTap,
        Color tituloColor = const Color(0xFF1C2E30),
      }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 13),
        child: Row(
          children: [
            Container(
              width: 38, height: 38,
              decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(12)),
              child: Center(child: Text(emoji, style: const TextStyle(fontSize: 18))),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(titulo, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: tituloColor)),
                  const SizedBox(height: 1),
                  Text(subtitulo, style: const TextStyle(fontSize: 12, color: Color(0xFFF5C554))),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: Color(0xFFF5C554), size: 18),
          ],
        ),
      ),
    );
  }
}