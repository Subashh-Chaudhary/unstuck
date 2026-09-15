import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../config/dependency_injection.dart';
import '../../../../screens/login_screen.dart';
import '../cubit/auth_cubit.dart';

/// Page entrypoint for Login following VGV architecture.
/// Wraps [LoginView] with [BlocProvider<AuthCubit>].
class LoginPage extends StatelessWidget {
  const LoginPage({super.key});

  static Route<void> route() {
    return MaterialPageRoute<void>(builder: (_) => const LoginPage());
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => AuthCubit(
        authRepository: AppContainer.instance.authRepository,
      ),
      child: const LoginView(),
    );
  }
}

/// The presentation view for login.
class LoginView extends StatelessWidget {
  const LoginView({super.key});

  @override
  Widget build(BuildContext context) {
    return const LoginScreen();
  }
}
