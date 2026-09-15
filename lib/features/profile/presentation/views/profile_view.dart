import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../config/dependency_injection.dart';
import '../../../../screens/profile_screen.dart';
import '../cubit/profile_cubit.dart';

/// Page entrypoint for Profile following VGV architecture.
/// Wraps [ProfileView] with [BlocProvider<ProfileCubit>].
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  static Route<void> route() {
    return MaterialPageRoute<void>(builder: (_) => const ProfilePage());
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => ProfileCubit(
        authRepository: AppContainer.instance.authRepository,
      )..loadProfile(),
      child: const ProfileView(),
    );
  }
}

/// The presentation view for Profile.
class ProfileView extends StatelessWidget {
  const ProfileView({super.key});

  @override
  Widget build(BuildContext context) {
    return const ProfileScreen();
  }
}
