import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../auth_provider.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmPasswordController = TextEditingController();
  bool showPassword = false;
  bool showConfirmPassword = false;
  bool acceptedTerms = false;

  static const Color primary     = Color(0xFFC62300);
  static const Color primaryDark = Color(0xFF8D1B02);
  static const Color accent1     = Color(0xFFFAD017);
  static const Color accent2     = Color(0xFFDFC2F8);
  static const Color border      = Color(0xFFD4E8CE);
  static const Color text        = Color(0xFF1C2E30);
  static const Color muted       = Color(0xFFF5C554);

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _register(BuildContext context) async {
    final name = nameController.text.trim();
    final email = emailController.text.trim();
    final password = passwordController.text.trim();
    final confirm = confirmPasswordController.text.trim();
    final messenger = ScaffoldMessenger.of(context);

    if (name.isEmpty || email.isEmpty || password.isEmpty) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Por favor completa todos los campos')),
      );
      return;
    }
    if (password.length < 6) {
      messenger.showSnackBar(
        const SnackBar(content: Text('La contraseña debe tener al menos 6 caracteres')),
      );
      return;
    }
    if (password != confirm) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Las contraseñas no coinciden')),
      );
      return;
    }
    if (!acceptedTerms) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Debes aceptar los términos y condiciones')),
      );
      return;
    }

    final auth = context.read<AuthProvider>();

    final success = await auth.signUp(
      email: email,
      password: password,
      name: name,
    );

    if (!mounted) return;

    if (success) {
      messenger.showSnackBar(
        const SnackBar(content: Text('¡Bienvenido a TravelMex!')),
      );
      // NO navegamos manualmente a mano (antes: pushReplacementNamed
      // ('/inicio'), which replaced this screen with a bare HomeScreen,
      // with no bottom navigation bar). AuthGate listens
      // to AuthProvider and shows AppShell automatically as soon as
      // auth.isAuthenticated pasa a true. Solo cerramos esta pantalla
      // (which was pushed with pushNamed from Login) to reveal
      // revelar AuthGate debajo.
      Future.delayed(const Duration(seconds: 1), () {
        if (mounted) Navigator.of(context).popUntil((route) => route.isFirst);
      });
    } else {
      messenger.showSnackBar(
        SnackBar(content: Text(auth.error ?? 'Error al registrarse')),
      );
    }
  }

  Future<void> _signInWithGoogle(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final auth = context.read<AuthProvider>();
    final success = await auth.signInWithGoogle();

    if (!success && auth.error != null) {
      messenger.showSnackBar(SnackBar(content: Text(auth.error!)));
    }
    // Si success == true, AuthGate se encarga de mostrar AppShell solo.
  }

  InputDecoration _fieldDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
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
    );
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
                // Encabezado
                Container(
                  height: 220,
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
                        'Únete a nuestra comunidad',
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
                        'Crea tu cuenta',
                        style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: text),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Regístrate para guardar tus viajes y reseñas',
                        style: TextStyle(fontSize: 13, color: muted),
                      ),
                      const SizedBox(height: 24),

                      const Text('NOMBRE COMPLETO', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: text, letterSpacing: 0.5)),
                      const SizedBox(height: 6),
                      TextField(
                        controller: nameController,
                        enabled: !auth.isSubmitting,
                        style: const TextStyle(fontSize: 14, color: text),
                        decoration: _fieldDecoration('Tu nombre'),
                      ),
                      const SizedBox(height: 14),

                      const Text('CORREO ELECTRÓNICO', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: text, letterSpacing: 0.5)),
                      const SizedBox(height: 6),
                      TextField(
                        controller: emailController,
                        enabled: !auth.isSubmitting,
                        keyboardType: TextInputType.emailAddress,
                        style: const TextStyle(fontSize: 14, color: text),
                        decoration: _fieldDecoration('correo@ejemplo.com'),
                      ),
                      const SizedBox(height: 14),

                      const Text('CONTRASEÑA', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: text, letterSpacing: 0.5)),
                      const SizedBox(height: 6),
                      TextField(
                        controller: passwordController,
                        enabled: !auth.isSubmitting,
                        obscureText: !showPassword,
                        style: const TextStyle(fontSize: 14, color: text),
                        decoration: _fieldDecoration('Mín. 6 caracteres').copyWith(
                          suffixIcon: IconButton(
                            icon: Icon(showPassword ? Icons.visibility : Icons.visibility_off, color: text),
                            onPressed: () => setState(() => showPassword = !showPassword),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),

                      const Text('CONFIRMAR CONTRASEÑA', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: text, letterSpacing: 0.5)),
                      const SizedBox(height: 6),
                      TextField(
                        controller: confirmPasswordController,
                        enabled: !auth.isSubmitting,
                        obscureText: !showConfirmPassword,
                        style: const TextStyle(fontSize: 14, color: text),
                        decoration: _fieldDecoration('Repite tu contraseña').copyWith(
                          suffixIcon: IconButton(
                            icon: Icon(showConfirmPassword ? Icons.visibility : Icons.visibility_off, color: text),
                            onPressed: () => setState(() => showConfirmPassword = !showConfirmPassword),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Terms
                      Row(
                        children: [
                          Checkbox(
                            value: acceptedTerms,
                            activeColor: primary,
                            onChanged: auth.isSubmitting
                                ? null
                                : (val) => setState(() => acceptedTerms = val ?? false),
                          ),
                          Expanded(
                            child: GestureDetector(
                              onTap: () => setState(() => acceptedTerms = !acceptedTerms),
                              child: const Text(
                                'Acepto los términos y condiciones',
                                style: TextStyle(fontSize: 13, color: text),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),

                      // Button
                      SizedBox(
                        height: 52,
                        child: ElevatedButton(
                          onPressed: auth.isSubmitting
                              ? null
                              : () => _register(context),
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
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                              : const Text(
                            'Registrarse',
                            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Divider
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 4),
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
                      const SizedBox(height: 16),

                      // Login social
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: auth.isSubmitting
                                  ? null
                                  : () => _signInWithGoogle(context),
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                side: const BorderSide(color: border, width: 1.5),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              child: const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text('G', style: TextStyle(fontSize: 16)),
                                  SizedBox(width: 8),
                                  Text('Google',
                                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: text)),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Apple Sign-In estará disponible cuando la app '
                                    'tenga versión para iOS.',
                                  ),
                                ),
                              ),
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                side: const BorderSide(color: border, width: 1.5),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              child: const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text('🍎', style: TextStyle(fontSize: 16)),
                                  SizedBox(width: 8),
                                  Text('Apple',
                                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: text)),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),

                      // Login
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text('¿Ya tienes cuenta? ', style: TextStyle(fontSize: 13, color: muted)),
                          GestureDetector(
                            onTap: () => Navigator.of(context).pushNamed('/login'),
                            child: const Text(
                              'Inicia sesión',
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
