import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'config/api_config.dart';
import 'models/reading_entry.dart';
import 'screens/bookshelf_screen.dart';
import 'screens/camera_scanner_screen.dart';
import 'screens/discover_screen.dart';
import 'screens/explanation_sheet.dart';
import 'screens/library_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/scan/scan_context_sheet.dart';
import 'screens/splash_screen.dart';
import 'services/connectivity_service.dart';
import 'services/theme_service.dart';
import 'theme/app_theme.dart';
import 'widgets/connectivity_banner.dart';
import 'widgets/responsive_navigation.dart';

final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await dotenv.load(fileName: '.env');
  } catch (e) {
    debugPrint('Notice: .env file not found or failed to load: $e');
  }

  if (ApiConfig.supabaseUrl.isNotEmpty && ApiConfig.supabaseAnonKey.isNotEmpty) {
    await Supabase.initialize(
      url: ApiConfig.supabaseUrl,
      publishableKey: ApiConfig.supabaseAnonKey,
    );
  }

  await ThemeService().init();
  await ConnectivityService().init();

  runApp(const UnstuckApp());
}

class UnstuckApp extends StatelessWidget {
  const UnstuckApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeService().themeModeNotifier,
      builder: (context, themeMode, _) {
        return MaterialApp(
          navigatorKey: rootNavigatorKey,
          title: 'Unstuck - AI Reading Companion',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: themeMode,
          builder: (context, child) {
            return ConnectivityBanner(
              navigatorKey: rootNavigatorKey,
              child: child ?? const SizedBox.shrink(),
            );
          },
          home: const SplashScreen(),
        );
      },
    );
  }
}

/// The main application shell hosting 5 destinations:
/// - Index 0: [LibraryScreen] — personal reading log with saved entries
/// - Index 1: [DiscoverScreen] — community quotes & highlights (Coming Soon)
/// - Index 2: Scan (center action pill) — opens [ScanContextSheet] then [CameraScannerScreen]
/// - Index 3: [BookshelfScreen] — 3 shelves: Currently Reading, Want to Read, Completed
/// - Index 4: [ProfileScreen] — reading stats, preferences & sign-out
class MainHomeScreen extends StatefulWidget {
  final int initialTabIndex;

  const MainHomeScreen({
    super.key,
    this.initialTabIndex = 0,
  });

  @override
  State<MainHomeScreen> createState() => _MainHomeScreenState();
}

/// Alias for [MainHomeScreen]
typedef MainShell = MainHomeScreen;

class _MainHomeScreenState extends State<MainHomeScreen> {
  late int _currentTabIndex;

  @override
  void initState() {
    super.initState();
    _currentTabIndex = widget.initialTabIndex;
  }

  void _onTabSelected(int index) {
    if (index == 2) {
      _openScanFlow();
      return;
    }
    setState(() {
      _currentTabIndex = index;
    });
  }

  Future<void> _openScanFlow() async {
    // 1. Show the pre-scan context sheet (book picker or quick scan)
    final scanContext = await ScanContextSheet.show(context);
    if (!mounted || scanContext == null) return;

    // 2. Open CameraScannerScreen with the chosen ScanContext
    final newEntry = await Navigator.of(context).push<ReadingEntry>(
      MaterialPageRoute(
        builder: (_) => CameraScannerScreen(
          scanContext: scanContext,
          onScanCompleted: (ReadingEntry entry) {},
          onOpenSavedHistory: () {
            setState(() {
              _currentTabIndex = 0;
            });
            Navigator.of(context).pop();
          },
        ),
      ),
    );

    if (newEntry != null && mounted) {
      ExplanationSheet.show(context, newEntry);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ResponsiveNavigation(
      currentIndex: _currentTabIndex,
      onTabSelected: _onTabSelected,
      onScanTap: _openScanFlow,
      child: IndexedStack(
        index: _currentTabIndex,
        children: const [
          LibraryScreen(),
          DiscoverScreen(),
          SizedBox.shrink(), // Placeholder for Scan action
          BookshelfScreen(),
          ProfileScreen(),
        ],
      ),
    );
  }
}
