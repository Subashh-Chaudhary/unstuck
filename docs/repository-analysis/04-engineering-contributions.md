# Project Unstuck — Evaluation of Engineering Contributions

## 1. Authorship & Verification Context

- **Git history evidence**: All **50 commits** in the repository's `git log` (from `e48029d` through `0d40d33`) are authored under **`Subash Tharu`**.
- **Scope caveat**: While commit authorship points consistently to a single contributor (`Subash Tharu`), git history does not automatically prove whether specific refactors (for example, the `lib/features/` Clean Architecture/Cubit scaffolding or boilerplate templates) were handwritten, adapted from templates/skills (`skills-lock.json` / `.agents`), or AI-assisted. Therefore, before emphasizing any specific subsystem in interviews or on a CV, **confirm your personal hands-on familiarity and ownership**, especially for:
  - The geometric math in `OcrService` (`_resolveBestRotation`, `_projectLineToScreen`, JPEG/PNG header parsing).
  - The custom canvas rendering in `WordLineScanOverlayPainter`.
  - The PostgreSQL schema, RLS policies, and triggers in `supabase/migrations/`.
  - The Clean Architecture/Cubit layer in `lib/features/` (which is currently only partially integrated).

---

## 2. Classification of Codebase Work by Maturity

### A. Genuinely Implemented & Production-Active Work
These areas contain substantive, working logic wired into the active user flow:

1. **Spatial OCR Pipeline & Adaptive Paragraph Clustering** (`lib/services/ocr_service.dart`, `lib/services/paragraph_extractor.dart`, `lib/models/scanned_passage.dart`):
   - Real ML Kit `TextRecognizer` integration with Y-band spatial sorting (`_rowBandTolerance = 12.0`), IoU bounding-box deduplication (`_deduplicationIouThreshold = 0.6`), rotation-aware screen-to-image projection, header-only PNG/JPEG dimension decoding (`_getImageSize`), median line-height adaptive paragraph clustering (`_paragraphGapMultiple = 1.6`), noise line filtering, and end-of-line hyphenation rejoining.
2. **Custom Camera Viewfinder & Animated Scanning UI** (`lib/screens/camera_scanner_screen.dart`):
   - Full `CameraController` lifecycle management (`WidgetsBindingObserver`), permission handling, multi-camera switching, torch toggle, clamped zoom cycling, adjustable 3-mode aperture (`NARROW`/`STANDARD`/`WIDE`), and two non-trivial `CustomPainter`s (`ViewfinderOverlayPainter`, `WordLineScanOverlayPainter`).
3. **Interactive Phrase Reader & Gemini AI Integration** (`lib/widgets/text_selection_overlay.dart`, `lib/screens/passage_selection_screen.dart`, `lib/services/gemini_service.dart`, `lib/screens/explanation_sheet.dart`):
   - Global phrase indexing, multi-phrase toggling within paragraphs, context depth cycling, structured Gemini system prompts with OCR quality guard, multi-model fallback list, state-machine multi-line response parser (`parseGeminiResponse`), typed error mapping (`GeminiServiceException`) with retry SnackBar, and stateful `ExplanationSheet` with bookmarking and formatted clipboard export.
4. **Full-Stack Supabase Backend & Multi-Flow Authentication** (`supabase/migrations/*.sql`, `supabase/seed.sql`, `supabase/email_templates/*.html`, `lib/services/auth_service.dart`, `lib/screens/login_screen.dart`, `lib/widgets/auth_profile_button.dart`):
   - Relational Postgres schema with enums, `pg_trgm` GIN indexes, RLS policies, `handle_new_user()`/`set_updated_at()` triggers, Google OAuth ID-token exchange, email/password sign-up & sign-in, 6–8 digit email OTP verification with resend cooldown, duplicate-account detection across Google/email providers, password reset flow, and guest mode.
5. **Library, Bookshelf, Onboarding & Design System** (`lib/screens/library_screen.dart`, `lib/screens/bookshelf_screen.dart`, `lib/screens/scan/scan_context_sheet.dart`, `lib/screens/onboarding/preference_onboarding_screen.dart`, `lib/screens/profile_screen.dart`, `lib/services/bookshelf_service.dart`, `lib/services/reading_entries_service.dart`, `lib/services/theme_service.dart`, `lib/theme/*`, `lib/widgets/responsive_navigation.dart`):
   - Paginated + debounced search in `LibraryScreen`, in-memory bookshelf caching (`BookshelfService`) for instant sheet rendering, Dart 3 sealed `ScanContext`, 5-step onboarding wizard backed by Supabase, dual dark/light Material 3 themes persisted via `SharedPreferences`, and responsive mobile bottom pill / tablet-desktop `NavigationRail`.
6. **Network Reachability Monitoring & Offline Recovery** (`lib/services/connectivity_service.dart`, `lib/screens/offline_screen.dart`):
   - Combines `connectivity_plus` with DNS reachability probing (`google.com`, `one.one.one.one`) and injectable test callbacks (`@visibleForTesting`), plus an auto-dismissing `OfflineScreen`.

### B. Partially Implemented / Partially Wired Work
1. **Clean Architecture & BLoC/Cubit Migration** (`lib/app.dart`, `lib/config/dependency_injection.dart`, `lib/config/router.dart`, `lib/features/*`):
   - `AppContainer`, `AppRouter`, repository interfaces/implementations, use cases, and 5 Cubits (`AuthCubit`, `LibraryCubit`, `BookshelfCubit`, `ProfileCubit`, `ScanCubit`) are implemented and provided at the root in `UnstuckRootApp`, **but** the feature `*View` classes merely render the legacy `lib/screens/*` stateful widgets, which still call singleton services directly.
2. **Personalized AI Explanations (`UserPreferences` → Gemini)**:
   - The database tables (`user_preferences`, `user_genres`), 5-step onboarding UI, `AuthService.fetchUserPreferences()`/`saveUserPreferences()`, and `UserPreferences.toGeminiContext()` prompt formatter are all built, and `GeminiService.analyzePassage()` accepts `userPrefs`, **but** `PassageSelectionScreen` never passes `userPrefs` to `analyzePassage()`.
3. **Tag Persistence on Saved Entries**:
   - `ReadingEntriesService.fetchMyEntries()` joins `reading_entry_tags` → `tags`, and `GeminiService` parses thematic tags, **but** `ReadingEntriesService.saveEntry()` does not insert tags into `tags` or `reading_entry_tags`.
4. **Global Offline Banner (`ConnectivityBanner`)**:
   - `lib/widgets/connectivity_banner.dart` is built and widget-tested, **but** it was dropped from the widget tree when `UnstuckRootApp` replaced the old `MaterialApp` builder in `main.dart`.

### C. Planned or Legacy / Unused Code
1. **`DiscoverScreen` (`lib/screens/discover_screen.dart`)**: Planned community quotes feed; currently static placeholder cards with `"Coming soon — stay tuned"`.
2. **`SavedHistoryScreen` (`lib/screens/saved_history_screen.dart`) & `ReadingEntry.initialEntries()`**: Legacy pre-Supabase mock history screen, superseded by `LibraryScreen`.
3. **Unused Artifacts**: `_AuthModalSheet` inside `lib/screens/profile_screen.dart`, `OfflineScreenPlaceholder` (`lib/features/offline/`), `AppLogger` (`lib/core/utils/logger.dart`), `ScannedPassageSelection.computeSmartContextCounts()`, and `path_provider` in `pubspec.yaml`.

---

## 3. High-Value Engineering Skills Demonstrated

| Engineering Competency | Concrete Evidence in Repository |
| :--- | :--- |
| **Applied Computer Vision / Geometry** | Screen-to-image coordinate projection across aspect-fill previews and 4 sensor rotations (`OcrService`), IoU duplicate line suppression, header-only PNG/JPEG SOF dimension parsing, and median-height adaptive paragraph clustering (`ParagraphExtractor`). |
| **LLM Integration & Prompt Reliability** | Structured prompt engineering with OCR-noise guard, low-temperature configuration (`0.2`), multi-model fallback loop, state-machine regex parser for multi-line LLM outputs, and typed exception mapping (`GeminiService`). |
| **Backend & Database Modeling** | Normalized PostgreSQL schema (9 tables), custom enums, `pg_trgm` GIN indexes for substring/full-text search, Row Level Security (RLS) policies, and PL/pgSQL triggers (`handle_new_user`, `set_updated_at`). |
| **Authentication & Edge-Case Handling** | Native Google Sign-In token exchange + Supabase email/password + 6–8 digit OTP flow, cross-provider duplicate-email detection, and offline-resilient sign-out fallback (`SignOutScope.local`). |
| **Custom Rendering & Responsive UI** | Multi-layer `CustomPainter` viewfinder and scanning animations, `BackdropFilter` floating pill nav bar vs. tablet/desktop `NavigationRail`, and dual dark/light Material 3 design token system. |
| **Performance & UX Optimization** | Avoiding full image bitmap decoding for dimensions, `BookshelfService` in-memory caching to eliminate modal spinner lag, debounced search (`250ms`), paginated queries (`range`), and `MediaQuery.sizeOf` / `viewInsetsOf` usage. |
| **Testability & Automated Testing** | Dependency-injectable reachability probes (`@visibleForTesting`), pure unit tests for spatial parsing/Gemini parser/models/auth provider detection, and widget tests across 13 test files. |
