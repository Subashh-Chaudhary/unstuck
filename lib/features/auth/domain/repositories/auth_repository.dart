import '../entities/auth_user.dart';

abstract class AuthRepository {
  Future<AuthUser?> getCurrentUser();
  Future<void> signInWithGoogle();
  Future<void> signOut();
  Future<bool> hasCompletedOnboarding();
  Future<void> markOnboardingComplete();
}
