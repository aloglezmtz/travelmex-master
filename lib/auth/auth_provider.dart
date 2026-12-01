import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart' show LaunchMode;
import '../shared/models/user_profile.dart';
import '../core/services/supabase_service.dart';

class AuthProvider extends ChangeNotifier {
  final SupabaseService _service = SupabaseService.instance;
  final GoTrueClient _auth = Supabase.instance.client.auth;
  StreamSubscription<AuthState>? _authStateSubscription;

  UserProfile? _profile;
  bool _isLoading = true; // solo la carga inicial de sesión (AuthGate)
  bool _isSubmitting = false; // login / registro / perfil en curso
  String? _error;

  AuthProvider() {
    _initialize();
  }

  UserProfile? get profile => _profile;
  bool get isAuthenticated => _profile != null;
  bool get isLoading => _isLoading;
  bool get isSubmitting => _isSubmitting;
  String? get error => _error;
  String? get userId => _profile?.id;

  Future<void> _initialize() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final currentUser = _auth.currentSession?.user ?? _auth.currentUser;
      if (currentUser != null) {
        await _loadProfileForUser(currentUser);
      }
    } catch (e) {
      _error = _parseAuthError(e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }

    // Escucha cambios de sesión que NO vienen de una llamada directa a
    // signIn/signUp — el caso más importante es Google Sign-In: el
    // usuario completa el login en el navegador externo, la app vuelve
    // al primer plano por el redirect, y Supabase emite el evento
    // "signedIn" aquí. Sin este listener, AuthGate nunca se enteraría
    // de que ya hay sesión activa.
    _authStateSubscription = _auth.onAuthStateChange.listen((data) async {
      final event = data.event;
      final user = data.session?.user;

      if (event == AuthChangeEvent.signedIn && user != null) {
        await _loadProfileForUser(user);
        notifyListeners();
      } else if (event == AuthChangeEvent.signedOut) {
        _profile = null;
        notifyListeners();
      }
    });
  }

  @override
  void dispose() {
    _authStateSubscription?.cancel();
    super.dispose();
  }

  Future<bool> signIn({
    required String email,
    required String password,
  }) async {
    _isSubmitting = true;
    _error = null;
    notifyListeners();

    try {
      final authResponse = await _auth.signInWithPassword(
        email: email,
        password: password,
      );

      final user = _extractUser(authResponse);
      if (user == null) {
        throw const AuthException(
            'No se pudo iniciar sesión. Revisa tus credenciales.');
      }

      await _loadProfileForUser(user);
      return true;
    } catch (e) {
      _error = _parseAuthError(e);
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  /// Google Sign-In → Supabase, vía el flujo de navegador externo
  /// (OAuth hospedado por Supabase). Esto NO requiere huella SHA-1 ni
  /// un OAuth Client de tipo Android — solo necesitas UN Client ID de
  /// tipo "Web application" pegado en el Dashboard de Supabase
  /// (Authentication → Providers → Google). No hace falta ningún
  /// archivo de constantes en el código: el Client ID vive solo en el
  /// Dashboard de Supabase.
  ///
  /// Esta función solo ABRE el navegador; el resultado real del login
  /// llega después, cuando el usuario vuelve a la app vía el redirect
  /// y el listener de onAuthStateChange (ver _initialize) detecta la
  /// nueva sesión y actualiza el perfil automáticamente.
  Future<bool> signInWithGoogle() async {
    _error = null;
    try {
      final launched = await _auth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: 'com.travelmex.gdl://login-callback',
        authScreenLaunchMode: LaunchMode.externalApplication,
      );
      if (!launched) {
        _error = 'No se pudo abrir la ventana de Google. Intenta de nuevo.';
        notifyListeners();
      }
      return launched;
    } catch (e) {
      _error = _parseAuthError(e);
      notifyListeners();
      return false;
    }
  }

  Future<bool> signUp({
    required String email,
    required String password,
    String? name,
    String? avatarUrl,
  }) async {
    _isSubmitting = true;
    _error = null;
    notifyListeners();

    try {
      final authResponse = await _auth.signUp(
        email: email,
        password: password,
        data: {
          if (name != null) 'name': name,
          if (avatarUrl != null) 'avatar_url': avatarUrl,
        },
      );

      final user = _extractUser(authResponse);
      // Si Supabase tiene "Confirm email" activado, signUp NO devuelve
      // sesion: sin sesion no hay auth.uid() y RLS rechaza el upsert
      // (error 42501). En ese caso el perfil lo crea el trigger y el
      // usuario debe confirmar su correo e iniciar sesion.
      if (user == null || authResponse.session == null) {
        throw const AuthException(
            'Registrado correctamente. Revisa tu correo para confirmar la cuenta y luego inicia sesion.');
      }

      try {
        final profile = await _service.upsertProfile(
          userId: user.id,
          email: email,
          name: name,
          avatarUrl: avatarUrl,
        );
        _profile = profile;
      } catch (e) {
        if (_isMissingProfilesTable(e)) {
          _profile = UserProfile(
            id: user.id,
            email: email,
            name: name,
            avatarUrl: avatarUrl,
          );
        } else {
          rethrow;
        }
      }

      return true;
    } catch (e) {
      _error = _parseAuthError(e);
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<void> signOut() async {
    _isSubmitting = true;
    _error = null;
    notifyListeners();

    try {
      await _auth.signOut();
      _profile = null;
    } catch (e) {
      _error = _parseAuthError(e);
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<bool> updateProfile({
    String? name,
    String? avatarUrl,
    String? bio,
    String? location,
  }) async {
    if (_profile == null) return false;

    _isSubmitting = true;
    _error = null;
    notifyListeners();

    try {
      final updatedProfile = await _service.upsertProfile(
        userId: _profile!.id,
        email: _profile!.email,
        name: name ?? _profile!.name,
        avatarUrl: avatarUrl,
        bio: bio,
        location: location,
      );

      _profile = updatedProfile;
      return true;
    } catch (e) {
      if (_isMissingProfilesTable(e)) {
        _error =
        'La tabla "profiles" no existe. Ejecuta sql/schema.sql en Supabase para habilitar el perfil.';
        return false;
      }
      _error = _parseAuthError(e);
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  /// Cambia la contraseña del usuario con sesión iniciada.
  Future<bool> changePassword(String newPassword) async {
    _isSubmitting = true;
    _error = null;
    notifyListeners();
    try {
      await _auth.updateUser(UserAttributes(password: newPassword));
      return true;
    } catch (e) {
      _error = _parseAuthError(e);
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  /// Cierra la sesión en TODOS los dispositivos (incluido este).
  Future<void> signOutEverywhere() async {
    _isSubmitting = true;
    _error = null;
    notifyListeners();
    try {
      await _auth.signOut(scope: SignOutScope.global);
      _profile = null;
    } catch (e) {
      _error = _parseAuthError(e);
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<void> _loadProfileForUser(User user) async {
    try {
      // 1. Try to load an existing profile
      final profile = await _service.fetchProfileByUserId(user.id);
      if (profile != null) {
        _profile = profile;
        return;
      }

      // 2. If it doesn't exist yet, try to create it
      try {
        _profile = await _service.upsertProfile(
          userId: user.id,
          email: user.email ?? '',
          name: user.email?.split('@').first,
        );
      } catch (upsertError) {
        // 3. If the upsert fails (RLS or otherwise), fall back to
        // minimal data from the auth session.
        debugPrint('Profile upsert failed, using auth session data: $upsertError');
        _profile = UserProfile(
          id: user.id,
          email: user.email ?? '',
          name: user.email?.split('@').first,
          avatarUrl: null,
        );
      }
    } catch (e) {
      if (_isMissingProfilesTable(e)) {
        _profile = UserProfile(
          id: user.id,
          email: user.email ?? '',
          name: user.email?.split('@').first,
          avatarUrl: null,
        );
        return;
      }
      // 4. Even if everything fails, never leave _profile null.
      debugPrint('Error loading profile: $e');
      _profile = UserProfile(
        id: user.id,
        email: user.email ?? '',
        name: user.email?.split('@').first,
        avatarUrl: null,
      );
    }
  }

  bool _isMissingProfilesTable(Object error) {
    final String message = error.toString().toLowerCase();
    return message.contains('la tabla "profiles"') ||
        message.contains('public.profiles');
  }

  User? _extractUser(dynamic authResponse) {
    return authResponse?.user ??
        authResponse?.session?.user ??
        (authResponse?.data is Map ? authResponse?.data['user'] : null);
  }

  String _parseAuthError(Object error) {
    final raw = error.toString();
    if (raw.contains('SocketException') ||
        raw.contains('ClientException') ||
        raw.contains('Failed host lookup')) {
      return 'No se pudo conectar con el servidor. Revisa tu internet y la URL de Supabase.';
    }
    if (error is AuthException) {
      final m = error.message.toLowerCase();
      if (m.contains('invalid login credentials')) {
        return 'Correo o contraseña incorrectos.';
      }
      if (m.contains('email not confirmed')) {
        return 'Tu correo aún no está confirmado. Revisa tu bandeja (y spam) y abre el enlace.';
      }
      if (m.contains('user already registered')) {
        return 'El correo ya está registrado. Por favor inicia sesión.';
      }
      if (m.contains('different from the old password')) {
        return 'La nueva contraseña debe ser diferente a la actual.';
      }
      if (m.contains('password should be at least')) {
        return 'La contraseña es muy corta (mínimo 6 caracteres).';
      }
      if (m.contains('invalid api key') || m.contains('apikey')) {
        return 'Llave de Supabase inválida. Revisa lib/core/constants/supabase_keys.dart.';
      }
      return error.message;
    }
    if (error is PostgrestException) {
      return error.message;
    }

    final message = error.toString();
    if (message.contains('Invalid login credentials')) {
      return 'Correo o contraseña incorrectos.';
    }
    if (message.contains('duplicated email')) {
      return 'El correo ya está registrado. Por favor inicia sesión.';
    }
    return message;
  }
}