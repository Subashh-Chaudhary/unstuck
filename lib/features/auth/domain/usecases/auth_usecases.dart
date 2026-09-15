import '../repositories/auth_repository.dart';

class SignInWithGoogleUseCase {
  const SignInWithGoogleUseCase(this._repository);

  final AuthRepository _repository;

  Future<void> call() => _repository.signInWithGoogle();
}

class SignOutUseCase {
  const SignOutUseCase(this._repository);

  final AuthRepository _repository;

  Future<void> call() => _repository.signOut();
}

class CheckOnboardingStatusUseCase {
  const CheckOnboardingStatusUseCase(this._repository);

  final AuthRepository _repository;

  Future<bool> call() => _repository.hasCompletedOnboarding();
}

class CompleteOnboardingUseCase {
  const CompleteOnboardingUseCase(this._repository);

  final AuthRepository _repository;

  Future<void> call() => _repository.markOnboardingComplete();
}
