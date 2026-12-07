# Project Unstuck — Technical Architecture & Technology Stack

## 1. Architectural Evolution & Current Hybrid State

Inspection of the codebase and git history (50 commits) reveals that **Project Unstuck** is currently in a **hybrid transitional architecture**:

1. **Original / Active Production Layer (`lib/screens/`, `lib/services/`, `lib/models/`, `lib/widgets/`, `lib/theme/`)**:
   - Stateful Flutter widgets (`LibraryScreen`, `BookshelfScreen`, `ProfileScreen`, `CameraScannerScreen`, `PassageSelectionScreen`, `ExplanationSheet`, `LoginScreen`, `PreferenceOnboardingScreen`) manage local UI state via `setState`, `ValueNotifier`, and `StreamBuilder`, and directly instantiate singleton services (`AuthService()`, `BookshelfService()`, `ReadingEntriesService()`, `ConnectivityService()`, `ThemeService()`) or per-use service objects (`GeminiService()`, `OcrService()`).
2. **Newly Introduced Clean Architecture / BLoC Layer (`lib/app.dart`, `lib/config/`, `lib/core/`, `lib/features/`)**:
   - Introduced in commits `3afd898` and `df013a8` (`AppContainer`, `AppRouter`, `UnstuckRootApp`, domain entities/repositories/use cases, and `AuthCubit`, `LibraryCubit`, `BookshelfCubit`, `ProfileCubit`, `ScanCubit` using `flutter_bloc` + `equatable`).
   - `main.dart` boots `UnstuckRootApp` (`lib/app.dart`), which wraps `MaterialApp` in `MultiRepositoryProvider` and `MultiBlocProvider`, and `MainHomeScreen` renders `LibraryView`, `DiscoverView`, `BookshelfView`, and `ProfileView` (plus `ScanPage.route()`).
   - **Important factual finding**: In `lib/features/*/presentation/views/*`, the `*View` widgets currently delegate straight to the existing `lib/screens/*` widgets (e.g., `LibraryView` returns `const LibraryScreen()`), and **none of the files in `lib/screens/` or `lib/widgets/` import `flutter_bloc` or read/listen to any Cubit**. Only `AuthCubit..checkAuth()` on `UnstuckRootApp` startup (and `Cubit` initialization inside `*Page` routes if navigated to directly) executes Cubit code today.

---

## 2. Project Directory Structure

```text
unstuck/
├── android/                           # Android platform project (Kotlin MainActivity, Gradle KTS, manifest)
├── assets/images/                     # App branding assets (logo.png, logo.svg)
├── lib/
│   ├── main.dart                      # Entrypoint: dotenv, Supabase, ThemeService, ConnectivityService init + MainHomeScreen shell
│   ├── app.dart                       # UnstuckRootApp: MultiRepositoryProvider, MultiBlocProvider, MaterialApp + ThemeMode listener
│   ├── config/
│   │   ├── api_config.dart            # Runtime env/dart-define loader for Gemini, Supabase, Google Web Client ID
│   │   ├── app_config.dart            # Static app metadata & key constants
│   │   ├── dependency_injection.dart  # AppContainer manual service locator & repository wiring
│   │   └── router.dart                # AppRouter named route generator ('/', '/login', '/onboarding', '/home')
│   ├── core/
│   │   ├── constants/app_constants.dart
│   │   ├── extensions/context_extensions.dart
│   │   ├── theme/app_theme.dart       # Re-exports ../../theme/app_theme.dart
│   │   └── utils/logger.dart          # AppLogger (defined; currently unused in screens/services)
│   ├── features/                      # Feature-first Clean Architecture + Cubit scaffolding
│   │   ├── auth/                      # AuthUser, AuthRepository(+Impl), usecases, AuthCubit/State, LoginPage/View
│   │   ├── bookshelf/                 # BookshelfRepository(+Impl), usecases, BookshelfCubit/State, BookshelfPage/View
│   │   ├── discover/                  # DiscoverPage/View (+ unused DiscoverScreenPlaceholder)
│   │   ├── library/                   # LibraryRepository(+Impl), usecases, LibraryCubit/State, LibraryPage/View (+ placeholder)
│   │   ├── offline/                   # OfflineScreenPlaceholder (unused)
│   │   ├── onboarding/                # PreferenceOnboardingPage/View (+ placeholder)
│   │   ├── profile/                   # ProfileCubit/State, ProfilePage/View (+ placeholder)
│   │   └── scan/                      # ScanContextRepository(+Impl using SharedPreferences), usecases, ScanCubit/State, ScanPage/View
│   ├── models/
│   │   ├── reading_entry.dart         # ReadingEntry + EntryType enum + Supabase JSON mapping + legacy initialEntries()
│   │   ├── scan_context.dart          # Dart 3 sealed class ScanContext (BookScanContext | QuickScanContext)
│   │   ├── scanned_passage.dart       # ParsedWord, ParsedTextLine, ParsedParagraph, ScannedPassageSelection
│   │   ├── user_book.dart             # UserBook + ReadingStatus enum + Supabase join mapping
│   │   └── user_preferences.dart      # UserPreferences + AgeRange, ReaderPersonality, ReadingDuration, SupportedLanguage
│   ├── screens/                       # Primary UI screens actively rendered at runtime
│   │   ├── splash_screen.dart
│   │   ├── login_screen.dart
│   │   ├── onboarding/preference_onboarding_screen.dart
│   │   ├── scan/scan_context_sheet.dart
│   │   ├── camera_scanner_screen.dart # Includes ViewfinderOverlayPainter & WordLineScanOverlayPainter
│   │   ├── passage_selection_screen.dart
│   │   ├── explanation_sheet.dart
│   │   ├── library_screen.dart
│   │   ├── bookshelf_screen.dart
│   │   ├── discover_screen.dart
│   │   ├── profile_screen.dart
│   │   ├── offline_screen.dart
│   │   └── saved_history_screen.dart  # Legacy pre-Supabase static-list screen (currently unreferenced)
│   ├── services/                      # Business logic, ML Kit OCR, Gemini AI, Supabase, Connectivity, Theme
│   │   ├── auth_service.dart
│   │   ├── bookshelf_service.dart
│   │   ├── connectivity_service.dart
│   │   ├── gemini_service.dart
│   │   ├── ocr_service.dart
│   │   ├── paragraph_extractor.dart
│   │   ├── reading_entries_service.dart
│   │   └── theme_service.dart
│   ├── theme/                         # Design tokens & Material 3 light/dark ThemeData
│   │   ├── app_colors.dart
│   │   ├── app_spacing.dart
│   │   ├── app_theme.dart
│   │   └── app_typography.dart
│   └── widgets/
│       ├── auth_profile_button.dart   # Reactive Supabase AuthState header avatar + account bottom sheet
│       ├── connectivity_banner.dart   # Animated top banner (currently unmounted in app.dart)
│       ├── responsive_navigation.dart # Adaptive mobile bottom pill bar vs tablet/desktop NavigationRail
│       └── text_selection_overlay.dart# Phrase-level interactive passage reader widget
├── supabase/
│   ├── config.toml                    # Local Supabase CLI project config (PostgreSQL 17, Auth, Studio, Storage)
│   ├── migrations/
│   │   ├── 20260827000000_initial_schema.sql
│   │   └── 20260909000000_user_preferences.sql
│   ├── seed.sql                       # Initial genres and system tags
│   └── email_templates/*.html         # 6 custom dark-themed HTML auth email templates + README.md
└── test/                              # 13 unit & widget test files covering models, services, widgets, screens
```

---

## 3. Application Entry Point, Initialization & Routing

1. **`lib/main.dart` (`main()`)**:
   - Calls `WidgetsFlutterBinding.ensureInitialized()`.
   - Loads `.env` via `flutter_dotenv` inside a non-fatal `try/catch` (allowing `--dart-define` fallback in CI/tests).
   - Conditionally initializes `Supabase.initialize(url: ..., publishableKey: ...)` when `ApiConfig.supabaseUrl` and `ApiConfig.supabaseAnonKey` are non-empty.
   - Awaits `ThemeService().init()` (reads `selected_theme_mode` from `SharedPreferences`) and `ConnectivityService().init()` (subscribes to `connectivity_plus` and performs initial DNS lookup).
   - Mounts `const UnstuckRootApp()`.
2. **`lib/app.dart` (`UnstuckRootApp`)**:
   - Wraps the widget tree in `MultiRepositoryProvider` and `MultiBlocProvider` backed by `AppContainer.instance`.
   - Subscribes to `ThemeService().themeModeNotifier` via `ValueListenableBuilder<ThemeMode>`.
   - Configures `MaterialApp` with `AppTheme.lightTheme`, `AppTheme.darkTheme`, `navigatorKey: container.navigatorKey`, and `onGenerateRoute: AppRouter.onGenerateRoute`.
3. **Navigation Architecture**:
   - **Top-level named routes (`AppRouter`)**: `'/'` (`SplashScreen`), `'/login'` (`LoginPage`), `'/onboarding'` (`PreferenceOnboardingPage`), `'/home'` (`MainHomeScreen`).
   - **Imperative `Navigator` transitions**: `SplashScreen`, `LoginScreen`, `PreferenceOnboardingScreen`, `MainHomeScreen._openScanFlow()`, `CameraScannerScreen`, `PassageSelectionScreen`, `OfflineScreen`, and `AuthProfileButton` push/replace routes directly using `MaterialPageRoute` or `PageRouteBuilder` (fade transitions) and `showModalBottomSheet` for `ScanContextSheet` and `ExplanationSheet`.
   - **Adaptive Root Shell (`MainHomeScreen` + `ResponsiveNavigation`)**: Uses an `IndexedStack` for tabs `0` (Library), `1` (Discover), `3` (Bookshelf), `4` (Profile), while tab index `2` intercepts taps to trigger `_openScanFlow()` without switching tabs. Breakpoints: `< 600px` mobile floating blurred pill bar; `600–899px` compact `NavigationRail`; `>= 900px` extended `NavigationRail`.

---

## 4. Data Flow & Persistence Layers

### Local Persistence
- **`SharedPreferences`**:
  - `ThemeService` stores/restores `selected_theme_mode` (`'dark'`, `'light'`, `'system'`).
  - `ScanContextRepositoryImpl` stores/restores `unstuck_last_scan_context` JSON (written for the Cubit layer, though `ScanContextSheet` currently does not read from it).
- **In-Memory Caching**:
  - `BookshelfService` caches `List<UserBook>? _cachedBooks`, returning cached data immediately on `ScanContextSheet` init and mutating the cache optimistically on `upsertBook`, `updateStatus`, and `removeBook`.
- **Temporary Files**:
  - `camera` plugin saves captured JPEG frames to temporary paths, passed to `OcrService.processImage(imagePath)`.

### Remote Backend (Supabase / PostgreSQL)
Defined across two SQL migrations in `supabase/migrations/`:
- **Schema tables**: `profiles` (1:1 with `auth.users`, auto-created by `handle_new_user()` trigger, tracks `has_completed_onboarding` and `preferred_language`), `genres`, `user_genres`, `books`, `book_genres`, `user_books` (unique `(user_id, book_id)`, `reading_status_enum`), `tags`, `reading_entries` (`entry_type_enum`: `'quote' | 'vocabulary' | 'note' | 'explanation'`), `reading_entry_tags`, and `user_preferences` (`age_range`, `reader_personality`, `reading_duration`, `preferred_language`).
- **Indexes & Extensions**: `uuid-ossp`, `pg_trgm` GIN trigram indexes on `(title || ' ' || author)` in `books` and `(target_content || ' ' || analysis)` in `reading_entries`, plus composite user indexes (`idx_user_books_user_status`, `idx_reading_entries_user`, partial `idx_reading_entries_bookmarked`).
- **Security**: Row Level Security (RLS) enabled on all 9 tables; triggers for `set_updated_at()` and `SECURITY DEFINER` `handle_new_user()`.

---

## 5. Verified Technology Stack

Every technology listed below was verified in `pubspec.yaml` and traced to actual usage in source files:

| Category | Technology / Package | Version (`pubspec.yaml`) | Verified Usage in Codebase |
| :--- | :--- | :--- | :--- |
| **Language** | Dart | SDK `^3.12.2` | Null safety, `sealed class ScanContext`, Dart 3 pattern matching (`switch`), records `(int, Set<int>, String)`. |
| **UI Framework** | Flutter | SDK | Material 3 UI, `CustomPainter` (`ViewfinderOverlayPainter`, `WordLineScanOverlayPainter`), `CustomScrollView`/Slivers, `AnimationController`, `BackdropFilter`. |
| **State Management (Active UI)** | `StatefulWidget`, `ValueNotifier`, `StreamBuilder` | Flutter SDK | Screen-local state (`setState`), `ThemeService().themeModeNotifier`, `ConnectivityService().isConnectedNotifier`, `AuthService().authStateChanges`. |
| **State Management (Scaffolded/Partial)** | `flutter_bloc`, `bloc`, `equatable` | `^9.1.1` / `^9.1.0` / `^2.0.7` | `UnstuckRootApp` + 5 Cubits (`AuthCubit`, `LibraryCubit`, `BookshelfCubit`, `ProfileCubit`, `ScanCubit`) with sealed `Equatable` states. |
| **Architecture & DI** | Feature-first Clean Architecture + Service Singletons | Custom (`AppContainer`) | Repositories (`*RepositoryImpl`), use cases (`*UseCase`), and factory singletons (`AuthService`, `BookshelfService`, `ReadingEntriesService`, `ConnectivityService`, `ThemeService`). |
| **AI / LLM** | `google_generative_ai` | `^0.4.7` | `GeminiService` generates plain-English translations, literary analysis, and tags using `GenerativeModel` with system instructions, `temperature: 0.2`, `maxOutputTokens: 1024`, 25s timeout, and model fallback list. |
| **On-Device OCR** | `google_mlkit_text_recognition` | `^0.16.0` | `OcrService` runs `TextRecognizer(script: TextRecognitionScript.latin)` to extract blocks, lines, word elements, and bounding boxes offline on Android/iOS. |
| **Camera & Permissions** | `camera`, `permission_handler` | `^0.12.0+2` / `^12.0.3` | `CameraScannerScreen` handles camera permissions, multi-lens switching, torch/flash mode, zoom clamping, lifecycle disposal/re-init, and `takePicture()`. |
| **Backend & Database** | `supabase_flutter` | `^2.8.0` | Supabase Auth (OAuth ID token, email/password, OTP, password reset) + PostgREST queries/upserts/pagination on `profiles`, `books`, `user_books`, `reading_entries`, `genres`, `user_genres`, `user_preferences`. |
| **OAuth** | `google_sign_in` | `^6.2.2` | `AuthService.signInWithGoogle()` retrieves Google `idToken` and `accessToken` using `serverClientId: ApiConfig.googleWebClientId` and exchanges them via `signInWithIdToken`. |
| **Local Storage** | `shared_preferences` | `^2.2.0` | `ThemeService` persists theme preference; `ScanContextRepositoryImpl` persists last scan context. |
| **Connectivity** | `connectivity_plus` + `dart:io` | `^7.3.1` | `ConnectivityService` listens to interface changes and verifies real internet reachability via DNS lookup (`google.com`, `one.one.one.one`). |
| **Config & Env** | `flutter_dotenv` | `^5.2.1` | Loads `.env` at startup; `ApiConfig` resolves `GEMINI_API_KEY`, `SUPABASE_URL`, `SUPABASE_ANON_KEY`, `GOOGLE_WEB_CLIENT_ID` with `--dart-define` fallback. |
| **Typography & Assets** | `google_fonts`, `flutter_svg`, `path_provider` | `^8.2.0` / `^2.0.10+1` / `^2.1.6` | `Playfair Display` & `Inter` typography (`AppTypography`), SVG logo & Google "G" icon rendering (`SvgPicture`). *(Note: `path_provider` is declared in `pubspec.yaml` but has no direct import in `lib/`.)* |
| **Testing & Linting** | `flutter_test`, `flutter_lints` | SDK / `^6.0.0` | 13 test files in `test/` + `analysis_options.yaml` (`flutter_lints`). |
| **Platform** | Android | Gradle KTS / Java 17 | `android/app/build.gradle.kts` (`com.example.unstuck`), `AndroidManifest.xml` (`CAMERA`, `INTERNET`, `ACCESS_NETWORK_STATE`). No `ios/`, `web/`, or desktop platform folders exist in the repository. |
