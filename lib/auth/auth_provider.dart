import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../shared/models/user_profile.dart';
import '../core/services/supabase_service.dart';
import '../core/constants/google_signin_keys.dart';

class AuthProvider extends ChangeNotifier {
  final SupabaseService _service = SupabaseService.instance;
  final GoTrueClient _auth = Supabase.instance.client.auth;

  UserProfile? _profile;
  bool _isLoading = true;
  String? _error;

  AuthProvider() {
    _initialize();
  }

  UserProfile? get profile => _profile;
  bool get isAuthenticated => _profile != null;
  bool get isLoading => _isLoading;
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
  }

  Future<bool> signIn({
    required String email,
    required String password,
  }) async {
    _isLoading = true;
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
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Google Sign-In → Supabase, vía el flujo signInWithIdToken.
  /// Requiere lib/core/constants/google_signin_keys.dart configurado
  /// (ver google_signin_keys.dart.example) y el proveedor Google
  /// activado en el Dashboard de Supabase. Si falta esa configuración,
  /// devuelve false con un mensaje de error claro en vez de romper la
  /// app — el login con correo/contraseña sigue funcionando igual.
  Future<bool> signInWithGoogle() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final googleSignIn = GoogleSignIn(
        serverClientId: googleWebClientId,
        scopes: ['email', 'profile'],
      );

      final googleUser = await googleSignIn.signIn();
      if (googleUser == null) {
        // El usuario cerró el selector de cuentas — no es un error.
        _isLoading = false;
        notifyListeners();
        return false;
      }

      final googleAuth = await googleUser.authentication;
      final idToken = googleAuth.idToken;
      final accessToken = googleAuth.accessToken;

      if (idToken == null) {
        throw const AuthException(
            'Google no devolvió un token válido. Intenta de nuevo.');
      }

      final authResponse = await _auth.signInWithIdToken(
        provider: OAuthProvider.google,
        idToken: idToken,
        accessToken: accessToken,
      );

      final user = _extractUser(authResponse);
      if (user == null) {
        throw const AuthException('No se pudo iniciar sesión con Google.');
      }

      await _loadProfileForUser(user);
      return true;
    } catch (e) {
      _error = _parseAuthError(e);
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> signUp({
    required String email,
    required String password,
    String? name,
    String? avatarUrl,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final authResponse = await _auth.signUp(
        email: email,
        password: password,
      );

      final user = _extractUser(authResponse);
      if (user == null) {
        throw const AuthException(
            'Registrado correctamente. Revisa tu correo para confirmar la cuenta.');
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
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> signOut() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _auth.signOut();
      _profile = null;
    } catch (e) {
      _error = _parseAuthError(e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> updateProfile({
    String? name,
    String? avatarUrl,
  }) async {
    if (_profile == null) return false;

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final updatedProfile = await _service.upsertProfile(
        userId: _profile!.id,
        email: _profile!.email,
        name: name ?? _profile!.name,
        avatarUrl: avatarUrl ?? _profile!.avatarUrl,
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
      _isLoading = false;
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
    if (error is AuthException) {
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
