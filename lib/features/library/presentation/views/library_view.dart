import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../config/dependency_injection.dart';
import '../../../../screens/library_screen.dart';
import '../cubit/library_cubit.dart';

/// Page entrypoint for Library following VGV architecture.
/// Wraps [LibraryView] with [BlocProvider<LibraryCubit>].
class LibraryPage extends StatelessWidget {
  const LibraryPage({super.key});

  static Route<void> route() {
    return MaterialPageRoute<void>(builder: (_) => const LibraryPage());
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => LibraryCubit(
        libraryRepository: AppContainer.instance.libraryRepository,
      )..loadEntries(),
      child: const LibraryView(),
    );
  }
}

/// The presentation view for Library.
class LibraryView extends StatelessWidget {
  const LibraryView({super.key});

  @override
  Widget build(BuildContext context) {
    return const LibraryScreen();
  }
}
