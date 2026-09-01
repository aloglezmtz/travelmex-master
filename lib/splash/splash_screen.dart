import 'package:flutter/material.dart';
import '../auth/auth_gate.dart';
import '../core/theme/app_theme.dart';

/// 🗺️ SplashScreen
/// First screen shown on cold start, matching the "s-splash" screen of
/// appPresentacion.html: logo, tagline, and a "Comenzar" button that
/// leads into AuthGate (which then shows Login or the app itself,
/// depending on whether there's an active session).
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [TmColors.primaryDark, TmColors.primary],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Spacer(flex: 3),
                Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(
                    color: TmColors.white.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(28),
                  ),
                  child: const Center(
                    child: Text('🗺️', style: TextStyle(fontSize: 48)),
                  ),
                ),
                const SizedBox(height: 24),
                RichText(
                  text: TextSpan(
                    style: TmTheme.light.textTheme.headlineLarge?.copyWith(
                      color: TmColors.white,
                      fontWeight: FontWeight.w800,
                    ),
                    children: const [
                      TextSpan(text: 'Travel'),
                      TextSpan(
                        text: 'Mex',
                        style: TextStyle(color: TmColors.accent),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Descubre Guadalajara como nunca\nantes la habías visto',
                  textAlign: TextAlign.center,
                  style: TmTheme.light.textTheme.bodyLarge?.copyWith(
                    color: TmColors.white.withValues(alpha: 0.85),
                    height: 1.4,
                  ),
                ),
                const Spacer(flex: 4),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.of(context).pushReplacement(
                        MaterialPageRoute(builder: (_) => const AuthGate()),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: TmColors.white,
                      foregroundColor: TmColors.primary,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(TmRadius.lg),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Comenzar',
                          style: TmTheme.light.textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: TmColors.primary,
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Icon(Icons.arrow_forward, size: 18, color: TmColors.primary),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 32),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
