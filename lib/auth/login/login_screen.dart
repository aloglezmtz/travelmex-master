import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../auth_provider.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  bool showPassword = false;

  static const Color primary     = Color(0xFFC62300);
  static const Color primaryDark = Color(0xFF8D1B02);
  static const Color accent1     = Color(0xFFFAD017);
  static const Color accent2     = Color(0xFFDFC2F8);
  static const Color border      = Color(0xFFD4E8CE);
  static const Color text        = Color(0xFF1C2E30);
  static const Color muted       = Color(0xFFF5C554);

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  Future<void> _signIn(BuildContext context) async {
    final email = emailController.text.trim();
    final password = passwordController.text.trim();

    final messenger = ScaffoldMessenger.of(context);

    if (email.isEmpty || password.isEmpty) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Por favor completa todos los campos')),
      );
      return;
    }

    final auth = context.read<AuthProvider>();
    final success = await auth.signIn(
      email: email,
      password: password,
    );

    if (!success) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text(auth.error ?? 'Error al iniciar sesión')),
      );
    }
    // Si success == true, NO navegamos manualmente: AuthGate escucha a
    // AuthProvider (Consumer) and shows AppShell automatically as
    // soon as auth.isAuthenticated flips to true. Navigating here by hand
    // (like it used to do with pushReplacementNamed('/inicio')) used to skip
    // the bottom navigation bar entirely (AppShell with its
    // 4 tabs) and left the user stuck on a Home screen with no way to reach
    // Map/Reviews/Profile.
  }

  Future<void> _signInWithGoogle(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final auth = context.read<AuthProvider>();
    final success = await auth.signInWithGoogle();

    if (!success && auth.error != null) {
      messenger.showSnackBar(SnackBar(content: Text(auth.error!)));
    }
    // Si success == true, AuthGate se encarga de mostrar AppShell solo
    // (ver comentario de _signIn arriba).
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Consumer<AuthProvider>(
        builder: (context, auth, child) {
          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Encabezado gradiente
                Container(
                  height: 250,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [primaryDark, primary],
                    ),
                    borderRadius: BorderRadius.only(
                      bottomLeft: Radius.circular(40),
                      bottomRight: Radius.circular(40),
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      RichText(
                        text: const TextSpan(
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                          children: [
                            TextSpan(text: 'Travel'),
                            TextSpan(
                              text: 'Mex',
                              style: TextStyle(color: accent1),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Descubre y comparte destinos increíbles',
                        style: TextStyle(fontSize: 13, color: Color(0x8CFFFFFF)),
                      ),
                      const SizedBox(height: 30),
                    ],
                  ),
                ),

                // Formulario
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 28, 24, 40),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Bienvenido de nuevo',
                        style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: text),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Inicia sesión para continuar',
                        style: TextStyle(fontSize: 13, color: muted),
                      ),
                      const SizedBox(height: 24),

                      const Text(
                        'CORREO ELECTRÓNICO',
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: text, letterSpacing: 0.5),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: emailController,
                        enabled: !auth.isSubmitting,
                        keyboardType: TextInputType.emailAddress,
                        style: const TextStyle(fontSize: 14, color: text),
                        decoration: InputDecoration(
                          hintText: 'correo@ejemplo.com',
                          filled: true,
                          fillColor: accent2,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(color: border, width: 1.5),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(color: border, width: 1.5),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(color: primary, width: 1.5),
                          ),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        ),
                      ),
                      const SizedBox(height: 14),

                      const Text(
                        'CONTRASEÑA',
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: text, letterSpacing: 0.5),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: passwordController,
                        enabled: !auth.isSubmitting,
                        obscureText: !showPassword,
                        style: const TextStyle(fontSize: 14, color: text),
                        decoration: InputDecoration(
                          hintText: '••••••••',
                          filled: true,
                          fillColor: accent2,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(color: border, width: 1.5),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(color: border, width: 1.5),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(color: primary, width: 1.5),
                          ),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                          suffixIcon: IconButton(
                            icon: Icon(
                              showPassword ? Icons.visibility : Icons.visibility_off,
                              color: text,
                            ),
                            onPressed: () => setState(() => showPassword = !showPassword),
                          ),
                        ),
                      ),

                      // Forgot password
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: () {},
                          style: TextButton.styleFrom(
                            padding: EdgeInsets.zero,
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: const Text(
                            '¿Olvidaste tu contraseña?',
                            style: TextStyle(fontSize: 12, color: primary, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Button
                      SizedBox(
                        height: 52,
                        child: ElevatedButton(
                          onPressed: auth.isSubmitting
                              ? null
                              : () => _signIn(context),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: primary,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: auth.isSubmitting
                              ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                              : const Text(
                            'Iniciar sesión',
                            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),

                      // Divider
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 18),
                        child: Row(
                          children: [
                            Expanded(child: Divider(color: border, thickness: 1)),
                            Padding(
                              padding: EdgeInsets.symmetric(horizontal: 12),
                              child: Text('o continúa con', style: TextStyle(fontSize: 12, color: muted)),
                            ),
                            Expanded(child: Divider(color: border, thickness: 1)),
                          ],
                        ),
                      ),

                      // Login social
                      Row(
                        children: [
                          Expanded(
                            child: _SocialButton(
                              label: 'Google',
                              icon: 'G',
                              onTap: auth.isSubmitting
                                  ? null
                                  : () => _signInWithGoogle(context),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _SocialButton(
                              label: 'Apple',
                              icon: '🍎',
                              onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Apple Sign-In estará disponible cuando la app '
                                    'tenga versión para iOS.',
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),

                      // Registro
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text('¿No tienes cuenta? ', style: TextStyle(fontSize: 13, color: muted)),
                          GestureDetector(
                            onTap: () => Navigator.of(context).pushNamed('/register'),
                            child: const Text(
                              'Regístrate',
                              style: TextStyle(fontSize: 13, color: primary, fontWeight: FontWeight.w700),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// 🔘 Reusable social sign-in button (Google / Apple), matching the
/// "o continúa con" row of appPresentacion.html.
class _SocialButton extends StatelessWidget {
  const _SocialButton({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final String icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 14),
        side: const BorderSide(color: _LoginScreenState.border, width: 1.5),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(icon, style: const TextStyle(fontSize: 16)),
          const SizedBox(width: 8),
          Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: _LoginScreenState.text,
            ),
          ),
        ],
      ),
    );
  }
}
