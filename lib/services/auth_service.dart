import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/api_config.dart';
import '../models/user_preferences.dart';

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

  /// Authenticates using email and password
  Future<AuthResponse> signInWithEmailPassword({
    required String email,
    required String password,
  }) async {
    final client = _supabase;
    if (client == null) {
      throw const AuthException('Supabase client is not initialized.');
    }
    try {
      final response = await client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
      debugPrint('Supabase email sign-in successful: ${response.user?.email}');
      return response;
    } catch (e) {
      debugPrint('AuthService.signInWithEmailPassword error: $e');
      rethrow;
    }
  }

  /// Creates a new user account with email, password, and optional full name
  Future<AuthResponse> signUpWithEmailPassword({
    required String email,
    required String password,
    String? fullName,
  }) async {
    final client = _supabase;
    if (client == null) {
      throw const AuthException('Supabase client is not initialized.');
    }
    try {
      final trimmedEmail = email.trim();
      final trimmedName = fullName?.trim();

      // Check if an account with this email already exists in profiles (e.g. registered with Google)
      try {
        final existingProfile = await client
            .from('profiles')
            .select('id, email')
            .eq('email', trimmedEmail)
            .maybeSingle();

        if (existingProfile != null) {
          throw const AuthException(
            'An account with this email already exists. If you previously signed in with Google, please tap "Continue with Google", or sign in with your password.',
          );
        }
      } catch (profileErr) {
        if (profileErr is AuthException) rethrow;
        // Proceed to auth.signUp if profiles table check is inaccessible
      }

      final response = await client.auth.signUp(
        email: trimmedEmail,
        password: password,
        data: trimmedName != null && trimmedName.isNotEmpty
            ? {'full_name': trimmedName}
            : null,
      );

      // Supabase email enumeration defense returns an empty identities list when user already exists
      if (response.user?.identities != null && response.user!.identities!.isEmpty) {
        throw const AuthException(
          'An account with this email already exists. If you previously signed in with Google, please tap "Continue with Google", or sign in with your password.',
        );
      }

      debugPrint('Supabase email sign-up successful: ${response.user?.email}');
      return response;
    } catch (e) {
      debugPrint('AuthService.signUpWithEmailPassword error: $e');
      rethrow;
    }
  }

  /// Verifies a 6-digit email OTP token (e.g. sent during sign-up confirmation)
  Future<AuthResponse> verifyEmailOtp({
    required String email,
    required String token,
    OtpType type = OtpType.signup,
  }) async {
    final client = _supabase;
    if (client == null) {
      throw const AuthException('Supabase client is not initialized.');
    }
    try {
      final response = await client.auth.verifyOTP(
        email: email.trim(),
        token: token.trim(),
        type: type,
      );
      debugPrint('AuthService.verifyEmailOtp successful: ${response.user?.email}');
      return response;
    } catch (e) {
      debugPrint('AuthService.verifyEmailOtp error: $e');
      rethrow;
    }
  }

  /// Resends an OTP verification code to the given email address
  Future<void> resendSignupOtp({
    required String email,
    OtpType type = OtpType.signup,
  }) async {
    final client = _supabase;
    if (client == null) {
      throw const AuthException('Supabase client is not initialized.');
    }
    try {
      await client.auth.resend(
        email: email.trim(),
        type: type,
      );
      debugPrint('AuthService.resendSignupOtp successful: $email');
    } catch (e) {
      debugPrint('AuthService.resendSignupOtp error: $e');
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

  // ─────────────────────────────────────────────────────────────
  // Onboarding helpers
  // ─────────────────────────────────────────────────────────────

  /// Returns `true` if the current user has already completed onboarding.
  /// Returns `false` if they haven't, or if the profile cannot be fetched.
  Future<bool> hasCompletedOnboarding() async {
    final user = currentUser;
    final client = _supabase;
    if (user == null || client == null) return false;

    try {
      final data = await client
          .from('profiles')
          .select('has_completed_onboarding')
          .eq('id', user.id)
          .maybeSingle();
      return (data?['has_completed_onboarding'] as bool?) ?? false;
    } catch (e) {
      debugPrint('Error checking onboarding status: $e');
      return false;
    }
  }

  /// Marks the user's onboarding as complete in `profiles`.
  Future<void> markOnboardingComplete() async {
    final user = currentUser;
    final client = _supabase;
    if (user == null || client == null) return;

    try {
      await client
          .from('profiles')
          .update({'has_completed_onboarding': true})
          .eq('id', user.id);
    } catch (e) {
      debugPrint('Error marking onboarding complete: $e');
    }
  }

  // ─────────────────────────────────────────────────────────────
  // User Preferences
  // ─────────────────────────────────────────────────────────────

  /// Fetches the user's preferences from `user_preferences`,
  /// joining genre names from `user_genres` + `genres`.
  Future<UserPreferences?> fetchUserPreferences() async {
    final user = currentUser;
    final client = _supabase;
    if (user == null || client == null) return null;

    try {
      // Fetch main preferences row
      final prefData = await client
          .from('user_preferences')
          .select()
          .eq('user_id', user.id)
          .maybeSingle();

      // Fetch preferred language from profiles (source of truth for language)
      final profileData = await client
          .from('profiles')
          .select('preferred_language')
          .eq('id', user.id)
          .maybeSingle();

      // Fetch selected genres
      final genreRows = await client
          .from('user_genres')
          .select('genre_id, genres(id, name)')
          .eq('user_id', user.id);

      final genreIds = <String>[];
      final genreNames = <String>[];
      for (final row in (genreRows as List)) {
        final genre = row['genres'] as Map<String, dynamic>?;
        if (genre != null) {
          genreIds.add(genre['id'] as String);
          genreNames.add(genre['name'] as String);
        }
      }

      final combinedJson = <String, dynamic>{
        'user_id': user.id,
        ...?(prefData),
        'preferred_language':
            profileData?['preferred_language'] ?? prefData?['preferred_language'] ?? 'en',
      };

      return UserPreferences.fromJson(
        combinedJson,
        genreIds: genreIds,
        genreNames: genreNames,
      );
    } catch (e) {
      debugPrint('Error fetching user preferences: $e');
      return null;
    }
  }

  /// Saves (upserts) the user's preferences.
  /// Also syncs [UserPreferences.preferredLanguage] to `profiles.preferred_language`.
  /// Handles genre selections by replacing rows in `user_genres`.
  Future<void> saveUserPreferences(UserPreferences prefs) async {
    final user = currentUser;
    final client = _supabase;
    if (user == null || client == null) return;

    try {
      // 1. Upsert main preferences
      await client.from('user_preferences').upsert(prefs.toJson());

      // 2. Sync language to profiles table
      await client
          .from('profiles')
          .update({'preferred_language': prefs.preferredLanguage})
          .eq('id', user.id);

      // 3. Replace genre selections
      if (prefs.selectedGenreIds.isNotEmpty) {
        // Delete existing selections
        await client.from('user_genres').delete().eq('user_id', user.id);

        // Re-insert new selections
        final rows = prefs.selectedGenreIds
            .map((gid) => {'user_id': user.id, 'genre_id': gid})
            .toList();
        await client.from('user_genres').insert(rows);
      }
    } catch (e) {
      debugPrint('Error saving user preferences: $e');
      rethrow;
    }
  }

  /// Fetches all available genres from the `genres` table.
  Future<List<Map<String, dynamic>>> fetchAllGenres() async {
    final client = _supabase;
    if (client == null) return [];

    try {
      final data = await client
          .from('genres')
          .select('id, name, description, icon_name')
          .order('name', ascending: true);
      return data;
    } catch (e) {
      debugPrint('Error fetching genres: $e');
      return [];
    }
  }

  // ─────────────────────────────────────────────────────────────
  // Sign Out & Password Reset
  // ─────────────────────────────────────────────────────────────

  /// Sends a password reset email using Supabase Auth
  Future<void> sendPasswordResetEmail(String email) async {
    final client = _supabase;
    if (client == null) {
      throw const AuthException('Supabase client is not initialized.');
    }
    try {
      await client.auth.resetPasswordForEmail(email.trim());
      debugPrint('Password reset email sent to $email');
    } catch (e) {
      debugPrint('AuthService.sendPasswordResetEmail error: $e');
      rethrow;
    }
  }

  /// Checks whether the user has a Google OAuth identity/provider linked
  bool hasGoogleAuth(User? user) {
    if (user == null) return false;
    final provider = user.appMetadata['provider'];
    if (provider == 'google') return true;
    final providers = user.appMetadata['providers'];
    if (providers is List && providers.contains('google')) return true;
    final identities = user.identities;
    if (identities != null && identities.any((i) => i.provider.toLowerCase() == 'google')) {
      return true;
    }
    return false;
  }

  /// Checks whether the user has an Email/Password identity/provider linked
  bool hasEmailAuth(User? user) {
    if (user == null) return false;
    final provider = user.appMetadata['provider'];
    if (provider == 'email') return true;
    final providers = user.appMetadata['providers'];
    if (providers is List && providers.contains('email')) return true;
    final identities = user.identities;
    if (identities != null && identities.any((i) => i.provider.toLowerCase() == 'email')) {
      return true;
    }
    // If user has an email address and primary provider was not exclusively google
    if (user.email != null && user.email!.isNotEmpty && provider != 'google') {
      return true;
    }
    return false;
  }

  /// Checks whether the user is exclusively a Google OAuth user (no email/password credentials)
  bool isGoogleUser(User? user) {
    return hasGoogleAuth(user) && !hasEmailAuth(user);
  }

  /// Resolves the user's best display name across metadata, profile, and email prefix
  String getUserDisplayName(User? user, [Map<String, dynamic>? profileData]) {
    if (user == null) return 'Guest Reader';
    final metaName = user.userMetadata?['full_name'] ?? user.userMetadata?['name'];
    if (metaName != null && metaName.toString().trim().isNotEmpty) {
      return metaName.toString().trim();
    }
    final profileName = profileData?['full_name'];
    if (profileName != null && profileName.toString().trim().isNotEmpty) {
      return profileName.toString().trim();
    }
    final email = user.email;
    if (email != null && email.contains('@')) {
      final local = email.split('@').first;
      if (local.isNotEmpty) {
        return local[0].toUpperCase() + local.substring(1);
      }
    }
    return 'Reader';
  }

  /// Signs the user out from both Google and Supabase.
  /// Gracefully handles offline scenarios and server timeouts.
  Future<void> signOut() async {
    try {
      final GoogleSignIn googleSignIn = GoogleSignIn(
        serverClientId: ApiConfig.googleWebClientId,
      );
      await googleSignIn.signOut().timeout(
        const Duration(seconds: 2),
        onTimeout: () => null,
      );
    } catch (e) {
      debugPrint('Google Sign-Out notice: $e');
    }

    try {
      await _supabase?.auth.signOut().timeout(
        const Duration(seconds: 3),
        onTimeout: () async {
          debugPrint('Supabase sign-out timeout, falling back to local');
          await _supabase?.auth.signOut(scope: SignOutScope.local);
        },
      );
    } catch (e) {
      debugPrint('Supabase sign-out network error (falling back to local): $e');
      try {
        await _supabase?.auth.signOut(scope: SignOutScope.local);
      } catch (_) {}
    }
  }
}
