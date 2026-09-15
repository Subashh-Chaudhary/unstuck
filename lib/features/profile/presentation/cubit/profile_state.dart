import 'package:equatable/equatable.dart';
import '../../../../models/user_preferences.dart';
import '../../../auth/domain/entities/auth_user.dart';

sealed class ProfileState extends Equatable {
  const ProfileState();

  @override
  List<Object?> get props => [];
}

final class ProfileInitial extends ProfileState {
  const ProfileInitial();
}

final class ProfileLoading extends ProfileState {
  const ProfileLoading();
}

final class ProfileLoaded extends ProfileState {
  const ProfileLoaded({
    this.user,
    required this.preferences,
  });

  final AuthUser? user;
  final UserPreferences preferences;

  ProfileLoaded copyWith({
    AuthUser? user,
    UserPreferences? preferences,
  }) {
    return ProfileLoaded(
      user: user ?? this.user,
      preferences: preferences ?? this.preferences,
    );
  }

  @override
  List<Object?> get props => [user, preferences];
}

final class ProfileError extends ProfileState {
  const ProfileError(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}
