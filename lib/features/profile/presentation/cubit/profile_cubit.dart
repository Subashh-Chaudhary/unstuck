import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../models/user_preferences.dart';
import '../../../../services/auth_service.dart';
import '../../../auth/domain/repositories/auth_repository.dart';
import 'profile_state.dart';

class ProfileCubit extends Cubit<ProfileState> {
  ProfileCubit({
    required this.authRepository,
    AuthService? authService,
  })  : _authService = authService ?? AuthService(),
        super(const ProfileInitial());

  final AuthRepository authRepository;
  final AuthService _authService;

  Future<void> loadProfile() async {
    emit(const ProfileLoading());
    try {
      final user = await authRepository.getCurrentUser();
      final prefs = await _authService.fetchUserPreferences();
      emit(ProfileLoaded(
        user: user,
        preferences: prefs ?? const UserPreferences(userId: ''),
      ));
    } catch (e) {
      emit(ProfileError(e.toString()));
    }
  }

  Future<void> savePreferences(UserPreferences preferences) async {
    final currentState = state;
    if (currentState is ProfileLoaded) {
      emit(currentState.copyWith(preferences: preferences));
    }
    try {
      await _authService.saveUserPreferences(preferences);
    } catch (e) {
      if (currentState is ProfileLoaded) {
        emit(currentState);
      }
    }
  }

  Future<void> signOut() async {
    try {
      await authRepository.signOut();
      emit(const ProfileInitial());
    } catch (e) {
      emit(ProfileError(e.toString()));
    }
  }
}
