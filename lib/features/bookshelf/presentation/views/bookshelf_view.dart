import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../config/dependency_injection.dart';
import '../../../../screens/bookshelf_screen.dart';
import '../cubit/bookshelf_cubit.dart';

/// Page entrypoint for Bookshelf following VGV architecture.
/// Wraps [BookshelfView] with [BlocProvider<BookshelfCubit>].
class BookshelfPage extends StatelessWidget {
  const BookshelfPage({super.key});

  static Route<void> route() {
    return MaterialPageRoute<void>(builder: (_) => const BookshelfPage());
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => BookshelfCubit(
        bookshelfRepository: AppContainer.instance.bookshelfRepository,
      )..loadBooks(),
      child: const BookshelfView(),
    );
  }
}

/// The presentation view for Bookshelf.
class BookshelfView extends StatelessWidget {
  const BookshelfView({super.key});

  @override
  Widget build(BuildContext context) {
    return const BookshelfScreen();
  }
}
