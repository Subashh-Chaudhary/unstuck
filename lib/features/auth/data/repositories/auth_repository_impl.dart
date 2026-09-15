import '../../../../services/auth_service.dart';
import '../../domain/entities/auth_user.dart';
import '../../domain/repositories/auth_repository.dart';

class AuthRepositoryImpl implements AuthRepository {
  const AuthRepositoryImpl(this._authService);

  final AuthService _authService;

  @override
  Future<AuthUser?> getCurrentUser() async {
    final user = _authService.currentUser;
    if (user == null) return null;

    return AuthUser(
      id: user.id,
      email: user.email ?? '',
      displayName: _authService.getUserDisplayName(user),
      avatarUrl: user.userMetadata?['avatar_url'] ?? user.userMetadata?['picture'],
    );
  }

  @override
  Future<void> signInWithGoogle() async {
    await _authService.signInWithGoogle();
  }

  @override
  Future<void> signOut() async {
    await _authService.signOut();
  }

  @override
  Future<bool> hasCompletedOnboarding() async {
    return _authService.hasCompletedOnboarding();
  }

  @override
  Future<void> markOnboardingComplete() async {
    await _authService.markOnboardingComplete();
  }
}
