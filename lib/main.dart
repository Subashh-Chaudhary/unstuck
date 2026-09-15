import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'app.dart';
import 'config/api_config.dart';
import 'features/bookshelf/presentation/views/bookshelf_view.dart';
import 'features/discover/presentation/views/discover_view.dart';
import 'features/library/presentation/views/library_view.dart';
import 'features/profile/presentation/views/profile_view.dart';
import 'features/scan/presentation/views/scan_view.dart';
import 'models/reading_entry.dart';
import 'screens/explanation_sheet.dart';
import 'screens/scan/scan_context_sheet.dart';
import 'services/connectivity_service.dart';
import 'services/theme_service.dart';
import 'widgets/responsive_navigation.dart';

Future<void> main() async {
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

  runApp(const UnstuckRootApp());
}

/// The main application shell hosting 5 destinations:
/// - Index 0: [LibraryView] — personal reading log with saved entries
/// - Index 1: [DiscoverView] — community quotes & highlights (Coming Soon)
/// - Index 2: Scan (center action pill) — opens [ScanContextSheet] then [ScanPage]
/// - Index 3: [BookshelfView] — 3 shelves: Currently Reading, Want to Read, Completed
/// - Index 4: [ProfileView] — reading stats, preferences & sign-out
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

    // 2. Open ScanPage with the chosen ScanContext
    final newEntry = await Navigator.of(context).push<ReadingEntry?>(
      ScanPage.route(
        scanContext: scanContext,
        onScanCompleted: (ReadingEntry entry) {},
        onOpenSavedHistory: () {
          setState(() {
            _currentTabIndex = 0;
          });
          Navigator.of(context).pop();
        },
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
          LibraryView(),
          DiscoverView(),
          SizedBox.shrink(), // Placeholder for Scan action
          BookshelfView(),
          ProfileView(),
        ],
      ),
    );
  }
}
