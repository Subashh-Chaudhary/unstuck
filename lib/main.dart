import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'config/api_config.dart';
import 'theme/app_theme.dart';
import 'models/reading_entry.dart';
import 'screens/splash_screen.dart';
import 'screens/camera_scanner_screen.dart';
import 'screens/explanation_sheet.dart';
import 'screens/saved_history_screen.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'widgets/responsive_navigation.dart';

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
      anonKey: ApiConfig.supabaseAnonKey,
    );
  }

  runApp(const UnstuckApp());
}



class UnstuckApp extends StatelessWidget {
  const UnstuckApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Unstuck - AI Reading Companion',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      home: const SplashScreen(),
    );
  }
}


class MainHomeScreen extends StatefulWidget {
  const MainHomeScreen({super.key});

  @override
  State<MainHomeScreen> createState() => _MainHomeScreenState();
}

class _MainHomeScreenState extends State<MainHomeScreen> {
  int _currentTabIndex = 0;
  final List<ReadingEntry> _entries = ReadingEntry.initialEntries();
  late ReadingEntry _selectedEntry;

  @override
  void initState() {
    super.initState();
    _selectedEntry = _entries.first;
  }

  void _onScanCompleted(ReadingEntry newEntry) {
    setState(() {
      _entries.insert(0, newEntry);
      _selectedEntry = newEntry;
      _currentTabIndex = 0; // Switch to AI Explanation tab
    });

    // Automatically show AI Explanation Sheet
    ExplanationSheet.show(context, newEntry);
  }

  void _toggleBookmark(ReadingEntry entry) {
    setState(() {
      entry.isBookmarked = !entry.isBookmarked;
    });
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isDesktop = size.width >= 900;

    Widget bodyContent;
    switch (_currentTabIndex) {
      case 0: // AI Explanation Tab
        bodyContent = ExplanationSheet(
          entry: _selectedEntry,
          onSaveToggle: () => _toggleBookmark(_selectedEntry),
        );
        break;
      case 1: // Camera Scanner Tab
        bodyContent = CameraScannerScreen(
          onScanCompleted: _onScanCompleted,
          onOpenSavedHistory: () {
            setState(() {
              _currentTabIndex = 2;
            });
          },
        );
        break;
      case 2: // Saved History Tab
      default:
        bodyContent = SavedHistoryScreen(
          entries: _entries,
          onEntryTapped: (entry) {
            setState(() {
              _selectedEntry = entry;
            });
          },
          onBookmarkToggled: _toggleBookmark,
        );
        break;
    }

    // On Desktop, display Master-Detail split view for Explanation and Saved History
    if (isDesktop && _currentTabIndex != 1) {
      return ResponsiveNavigation(
        currentIndex: _currentTabIndex,
        onTabSelected: (index) {
          setState(() {
            _currentTabIndex = index;
          });
        },
        child: Row(
          children: [
            // Left Master List
            Expanded(
              flex: 5,
              child: SavedHistoryScreen(
                entries: _entries,
                onEntryTapped: (entry) {
                  setState(() {
                    _selectedEntry = entry;
                  });
                },
                onBookmarkToggled: _toggleBookmark,
              ),
            ),
            const VerticalDivider(width: 1, color: Color(0xFF28282A)),
            // Right Detail Panel
            Expanded(
              flex: 6,
              child: Container(
                color: Theme.of(context).colorScheme.surfaceContainer,
                child: ExplanationSheet(
                  entry: _selectedEntry,
                  onSaveToggle: () => _toggleBookmark(_selectedEntry),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return ResponsiveNavigation(
      currentIndex: _currentTabIndex,
      onTabSelected: (index) {
        setState(() {
          _currentTabIndex = index;
        });
      },
      child: bodyContent,
    );
  }
}
