import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/api_config.dart';

/// Service managing user authentication with Supabase and Google Sign-In.
class AuthService {
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;
  AuthService._internal();

  SupabaseClient? get _supabase {
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  /// Active Supabase user, if signed in
  User? get currentUser => _supabase?.auth.currentUser;

  /// Active Supabase session, if signed in
  Session? get currentSession => _supabase?.auth.currentSession;

  /// Stream of Supabase auth state transitions
  Stream<AuthState> get authStateChanges =>
      _supabase?.auth.onAuthStateChange ?? const Stream.empty();

  /// Check whether a user is currently authenticated
  bool get isAuthenticated => currentUser != null;


  /// Performs Google Sign-In and exchanges ID Token with Supabase
  Future<AuthResponse> signInWithGoogle() async {
    try {
      final GoogleSignIn googleSignIn = GoogleSignIn(
        serverClientId: ApiConfig.googleWebClientId,
        scopes: const ['email', 'profile', 'openid'],
      );

      // 1. Trigger Google native sign-in dialog
      final GoogleSignInAccount? googleUser = await googleSignIn.signIn();
      if (googleUser == null) {
        throw const AuthException('Google Sign-In was canceled by user.');
      }

      // 2. Retrieve OAuth tokens
      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      final idToken = googleAuth.idToken;
      final accessToken = googleAuth.accessToken;

      if (idToken == null) {
        throw const AuthException('Missing Google ID Token.');
      }

      // 3. Authenticate with Supabase using ID Token
      final client = _supabase;
      if (client == null) {
        throw const AuthException('Supabase client is not initialized.');
      }

      final AuthResponse response = await client.auth.signInWithIdToken(
        provider: OAuthProvider.google,
        idToken: idToken,
        accessToken: accessToken,
      );

      debugPrint('Supabase sign-in successful: ${response.user?.email}');
      return response;
    } catch (e) {
      debugPrint('AuthService.signInWithGoogle error: $e');
      rethrow;
    }
  }

  /// Fetches profile metadata from public.profiles table
  Future<Map<String, dynamic>?> fetchUserProfile() async {
    final user = currentUser;
    final client = _supabase;
    if (user == null || client == null) return null;

    try {
      final data = await client
          .from('profiles')
          .select()
          .eq('id', user.id)
          .maybeSingle();
      return data;
    } catch (e) {
      debugPrint('Error fetching user profile: $e');
      return null;
    }
  }

  /// Signs the user out from both Google and Supabase
  Future<void> signOut() async {
    try {
      final GoogleSignIn googleSignIn = GoogleSignIn(
        serverClientId: ApiConfig.googleWebClientId,
      );
      await googleSignIn.signOut();
    } catch (e) {
      debugPrint('Google Sign-Out warning: $e');
    }
    await _supabase?.auth.signOut();
  }

}
