import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'config/app_config.dart';
import 'config/dependency_injection.dart';
import 'config/router.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/domain/repositories/auth_repository.dart';
import 'features/auth/presentation/cubit/auth_cubit.dart';
import 'features/bookshelf/domain/repositories/bookshelf_repository.dart';
import 'features/bookshelf/presentation/cubit/bookshelf_cubit.dart';
import 'features/library/domain/repositories/library_repository.dart';
import 'features/library/presentation/cubit/library_cubit.dart';
import 'features/profile/presentation/cubit/profile_cubit.dart';
import 'features/scan/domain/repositories/scan_context_repository.dart';
import 'features/scan/presentation/cubit/scan_cubit.dart';
import 'services/theme_service.dart';

/// App root used by the production bootstrap.
///
/// Provides top-level Repositories and Blocs according to VGV Clean Architecture.
class UnstuckRootApp extends StatelessWidget {
  const UnstuckRootApp({super.key});

  @override
  Widget build(BuildContext context) {
    final container = AppContainer.instance;

    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<AuthRepository>.value(value: container.authRepository),
        RepositoryProvider<BookshelfRepository>.value(value: container.bookshelfRepository),
        RepositoryProvider<LibraryRepository>.value(value: container.libraryRepository),
        RepositoryProvider<ScanContextRepository>.value(value: container.scanContextRepository),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider<AuthCubit>(
            create: (_) => AuthCubit(authRepository: container.authRepository)..checkAuth(),
          ),
          BlocProvider<LibraryCubit>(
            create: (_) => LibraryCubit(libraryRepository: container.libraryRepository),
          ),
          BlocProvider<BookshelfCubit>(
            create: (_) => BookshelfCubit(bookshelfRepository: container.bookshelfRepository),
          ),
          BlocProvider<ProfileCubit>(
            create: (_) => ProfileCubit(authRepository: container.authRepository),
          ),
          BlocProvider<ScanCubit>(
            create: (_) => ScanCubit(scanContextRepository: container.scanContextRepository),
          ),
        ],
        child: ValueListenableBuilder<ThemeMode>(
          valueListenable: ThemeService().themeModeNotifier,
          builder: (context, themeMode, _) {
            return MaterialApp(
              title: AppConfig.appName,
              debugShowCheckedModeBanner: false,
              theme: AppTheme.lightTheme,
              darkTheme: AppTheme.darkTheme,
              themeMode: themeMode,
              navigatorKey: container.navigatorKey,
              onGenerateRoute: AppRouter.onGenerateRoute,
            );
          },
        ),
      ),
    );
  }
}
