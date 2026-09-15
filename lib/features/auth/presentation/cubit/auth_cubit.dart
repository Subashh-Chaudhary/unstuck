import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/usecases/auth_usecases.dart';
import '../../domain/usecases/get_current_user_usecase.dart';
import 'auth_state.dart';

class AuthCubit extends Cubit<AuthState> {
  AuthCubit({
    required AuthRepository authRepository,
    GetCurrentUserUseCase? getCurrentUser,
    SignInWithGoogleUseCase? signInWithGoogle,
    SignOutUseCase? signOut,
    CheckOnboardingStatusUseCase? checkOnboardingStatus,
    CompleteOnboardingUseCase? completeOnboarding,
  })  : _getCurrentUser = getCurrentUser ?? GetCurrentUserUseCase(authRepository),
        _signInWithGoogle = signInWithGoogle ?? SignInWithGoogleUseCase(authRepository),
        _signOut = signOut ?? SignOutUseCase(authRepository),
        _checkOnboardingStatus = checkOnboardingStatus ?? CheckOnboardingStatusUseCase(authRepository),
        _completeOnboarding = completeOnboarding ?? CompleteOnboardingUseCase(authRepository),
        super(const AuthInitial());

  final GetCurrentUserUseCase _getCurrentUser;
  final SignInWithGoogleUseCase _signInWithGoogle;
  final SignOutUseCase _signOut;
  final CheckOnboardingStatusUseCase _checkOnboardingStatus;
  final CompleteOnboardingUseCase _completeOnboarding;

  Future<void> checkAuth() async {
    emit(const AuthLoading());
    try {
      final user = await _getCurrentUser();
      if (user != null) {
        emit(AuthAuthenticated(user));
      } else {
        emit(const AuthUnauthenticated());
      }
    } catch (e) {
      emit(AuthError(e.toString()));
    }
  }

  Future<void> signInWithGoogle() async {
    emit(const AuthLoading());
    try {
      await _signInWithGoogle();
      final user = await _getCurrentUser();
      if (user != null) {
        emit(AuthAuthenticated(user));
      } else {
        emit(const AuthUnauthenticated());
      }
    } catch (e) {
      emit(AuthError(e.toString()));
    }
  }

  Future<void> signInAsGuest() async {
    emit(const AuthGuest());
  }

  Future<void> signOut() async {
    emit(const AuthLoading());
    try {
      await _signOut();
      emit(const AuthUnauthenticated());
    } catch (e) {
      emit(AuthError(e.toString()));
    }
  }

  Future<bool> hasCompletedOnboarding() async {
    try {
      return await _checkOnboardingStatus();
    } catch (_) {
      return false;
    }
  }

  Future<void> completeOnboarding() async {
    try {
      await _completeOnboarding();
    } catch (_) {}
  }
}
