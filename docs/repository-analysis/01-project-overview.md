# Project Unstuck — Project Overview

## 1. What Is Project Unstuck?

**Unstuck** is a Flutter mobile reading companion (`com.example.unstuck`, version `1.0.0+1`) built around a camera-to-AI comprehension workflow. It helps readers who hit a difficult, archaic, philosophical, or dense passage in a physical book capture the page with their device camera, extract structured text on-device via Google ML Kit OCR, isolate the exact phrase they do not understand alongside its surrounding context, and generate a structured literary explanation using Google Gemini AI—then save those insights and associated books to a personal cloud library backed by Supabase.

---

## 2. The Problem It Solves

Reading dense non-fiction, philosophy, classic literature, or academic texts presents specific friction points:
- **Context loss in traditional lookups**: Looking up a single word in a dictionary or typing a sentence into a generic search/AI box strips away the surrounding paragraphs, book title, and authorial context needed to resolve pronouns, metaphors, and logical transitions.
- **Manual transcription friction**: Re-typing multi-line excerpts from a physical book interrupts reading flow.
- **Fragmented notes**: Insights from ad-hoc lookups are rarely preserved alongside the book and chapter they came from.

Unstuck addresses these together by combining **crop-aperture camera OCR**, **interactive phrase + context window selection**, **structured Gemini prompting**, and **cloud-synced reading logs & bookshelves**.

---

## 3. Intended Users

Based on the onboarding taxonomy (`lib/models/user_preferences.dart`), prompt design (`lib/services/gemini_service.dart`), and seed data (`supabase/seed.sql`, `supabase/migrations/20260909000000_user_preferences.sql`), the primary audience includes:
- **Curious Students & Academics**: Readers working through philosophy, epistemology, history, science, or dense coursework who want concise analytical breakdowns.
- **Deep Thinkers & Classic Literature Readers**: Readers tackling philosophical or literary works (e.g., *Meditations*, *A Room of One's Own*, *The Great Gatsby*) who want both plain-English clarity and literary/authorial context.
- **Multilingual & Casual Readers**: Readers who prefer explanations tailored to their reading style, age range, or non-English explanation language (`SupportedLanguage.all` supports 10 languages: `en`, `ne`, `hi`, `es`, `fr`, `de`, `pt`, `ja`, `zh`, `ar`).

---

## 4. Value Proposition

1. **Instant Scan-to-Clarity Loop**: Camera capture → on-device OCR → phrase selection → structured 3-part AI explanation (`PLAIN_ENGLISH`, `ANALYSIS`, `TAGS`).
2. **Context-Aware AI Explanations**: Attaches book metadata (`BookScanContext`) and surrounding sentences (`[PRECEDING CONTEXT]`, `[TARGET STUCK PHRASE]`, `[FOLLOWING CONTEXT]`) before querying Gemini, plus an OCR-noise guard instruction.
3. **Personal Knowledge Retention**: Persists analyzed passages to Supabase (`reading_entries`) and automatically tracks books (`books` + `user_books`) across reading shelves.
4. **Editorial Reading Experience**: Custom dark ("Boutique") and warm-parchment light themes (`AppTheme.darkTheme` / `AppTheme.lightTheme`) pairing `Playfair Display` serif excerpts with `Inter` sans-serif AI explanations, adaptive mobile bottom pill bar vs. tablet/desktop `NavigationRail`, and matching HTML transactional email templates.

---

## 5. Major Features & Implementation Status

| Feature Area | Implementation Status | Codebase Evidence |
| :--- | :--- | :--- |
| **Splash & Auth Routing Gate** | **Implemented** | `lib/screens/splash_screen.dart` animates branding, checks `AuthService.isAuthenticated` and `hasCompletedOnboarding()`, and routes to `LoginScreen`, `PreferenceOnboardingScreen`, or `MainHomeScreen`. |
| **Authentication (Google OAuth, Email/Password, OTP, Password Reset, Guest)** | **Implemented** | `lib/services/auth_service.dart`, `lib/screens/login_screen.dart`, `lib/widgets/auth_profile_button.dart`, `supabase/email_templates/*.html`. Supports Google ID token exchange with Supabase, email/password sign-up & sign-in, 6–8 digit email OTP verification with resend countdown, password reset emails, multi-provider detection, and guest browsing. |
| **5-Step Preference Onboarding Wizard** | **Implemented (save works; AI wiring partial)** | `lib/screens/onboarding/preference_onboarding_screen.dart`, `lib/models/user_preferences.dart`, `20260909000000_user_preferences.sql`. Collects genres, age range, reader personality, language, and reading duration and persists to Supabase; however, `PassageSelectionScreen` does not yet pass `userPrefs` into `GeminiService.analyzePassage()`. |
| **Pre-Scan Book Context Picker** | **Implemented** | `lib/screens/scan/scan_context_sheet.dart`, `lib/models/scan_context.dart`. Allows choosing an existing shelf book (with cache-first loading), entering title/author/chapter manually, or doing a zero-friction `QuickScanContext`. |
| **Camera Viewfinder & On-Device OCR** | **Implemented** | `lib/screens/camera_scanner_screen.dart`, `lib/services/ocr_service.dart`, `lib/services/paragraph_extractor.dart`. Live camera preview (`camera`), adjustable aperture (`NARROW`/`STANDARD`/`WIDE`), flash/zoom/camera-switch controls, `CustomPainter` laser/word-pill scanning HUD, ML Kit Latin text recognition, rotation-aware screen-to-image crop filtering, IoU deduplication, and adaptive paragraph clustering. |
| **Interactive Phrase & Context Selection** | **Implemented** | `lib/screens/passage_selection_screen.dart`, `lib/widgets/text_selection_overlay.dart`, `lib/models/scanned_passage.dart`. Phrase-level tap selection across paragraphs, multi-phrase toggle within a paragraph, and cycling context depth (`Off`, `±1`, `±2`). *(Note: context slicing operates on sentences/phrases rather than full paragraphs despite UI label.)* |
| **Gemini AI Literary Analysis & Explanation Sheet** | **Implemented (with minor sync caveats)** | `lib/services/gemini_service.dart`, `lib/screens/explanation_sheet.dart`. Multi-model fallback loop (`gemini-1.5-flash`, `gemini-2.0-flash`, `gemini-1.5-flash-8b`), state-machine response parser, typed `GeminiServiceException` + retry SnackBar, modal/screen sheet with Plain English, Critical Analysis, Thematic Tags, clipboard export, and bookmark toggle. |
| **Cloud Library & Search** | **Implemented** | `lib/screens/library_screen.dart`, `lib/services/reading_entries_service.dart`. Paginated (`pageSize = 20`) Supabase fetch, debounced `ilike` search (`250ms`), segmented category filter (`All`, `Quotes`, `Vocabulary`, `Notes`), scroll progress bar, bookmark toggle, and error/retry state. *(Note: `saveEntry` does not persist tags to `reading_entry_tags` yet.)* |
| **Bookshelf Management** | **Implemented** | `lib/screens/bookshelf_screen.dart`, `lib/services/bookshelf_service.dart`, `lib/models/user_book.dart`. Displays 3 shelves (`Currently Reading`, `Want to Read`, `Completed`), supports status moves (including `DNF`, which hides the card from the 3 visible shelves) and book removal, with in-memory caching. |
| **Profile, Stats & Theme Switching** | **Implemented (contains a query bug)** | `lib/screens/profile_screen.dart`, `lib/services/theme_service.dart`. Displays profile, linked auth badges, Dark/Light/System theme selector persisted via `SharedPreferences`, onboarding re-entry, password reset, and sign-out. *(Note: `_loadData()` queries `books` with `.eq('user_id', userId)`, but `books` has `created_by` rather than `user_id`.)* |
| **Network Connectivity Service & Offline Screen** | **Partially Wired** | `lib/services/connectivity_service.dart`, `lib/screens/offline_screen.dart`, `lib/widgets/connectivity_banner.dart`. `ConnectivityService` probes DNS reachability (`google.com` / `one.one.one.one`) and `OfflineScreen` is pushed from `LibraryScreen` error state, but `ConnectivityBanner` is no longer mounted in `UnstuckRootApp` (`lib/app.dart`). |
| **Discover Community Feed** | **Planned / Placeholder UI** | `lib/screens/discover_screen.dart`. Renders static decorative preview cards and a `"Coming soon — stay tuned"` badge. |
| **Clean Architecture + BLoC/Cubit Layer** | **Scaffolded / Partially Wired** | `lib/app.dart`, `lib/config/dependency_injection.dart`, `lib/config/router.dart`, `lib/features/*`. `UnstuckRootApp` provides repositories and 5 Cubits, and `MainHomeScreen` renders feature `*View` wrappers, but the underlying `lib/screens/*` widgets still call singleton services directly rather than consuming Cubit states. |

---

## 6. Complete User Journey & Feature Interaction

```text
[App Launch: main.dart -> UnstuckRootApp -> AppRouter('/')]
   │
   ▼
[SplashScreen] (1.8s min animation, tap-to-skip)
   ├── Not authenticated ──► [LoginScreen]
   │                            ├── Email/Password Sign-Up ─► [6–8 Digit OTP View] ─┐
   │                            ├── Email/Password Sign-In / Google Sign-In ────────┤
   │                            └── Explore as Guest ───────────────────────────────┤
   │                                                                                ▼
   └── Authenticated ──► hasCompletedOnboarding()? ──(false)──► [PreferenceOnboardingScreen]
                              │                                    (5-step skippable wizard -> Supabase)
                              └──(true)─────────────────────────────────────────────┤
                                                                                    ▼
                                                                           [MainHomeScreen]
                                             ┌──────────────┬───────────────┬───────┴────────┐
                                             ▼              ▼               ▼                ▼
                                      [LibraryView]  [DiscoverView]  [BookshelfView]  [ProfileView]
                                      (saved scans)  (coming soon)   (3 shelves)      (stats/theme/auth)
                                                            │
                                             Center Hero Scan Button (Tab 2)
                                                            │
                                                            ▼
                                                   [ScanContextSheet]
                                         (Shelf book / Manual book / Quick Scan)
                                                            │
                                                            ▼
                                                  [CameraScannerScreen]
                                    (Aperture crop + ML Kit OCR + ParagraphExtractor)
                                                            │
                                                            ▼
                                                 [PassageSelectionScreen]
                                    (Tap phrases + adjust ±0/1/2 context + Gemini AI)
                                        ├── Fire-and-forget ReadingEntriesService.saveEntry()
                                        └── Fire-and-forget BookshelfService.upsertBook() (if manual)
                                                            │
                                                            ▼
                                                   [ExplanationSheet]
                                    (Plain English, Literary Analysis, Tags, Copy, Bookmark)
```

### Cross-Feature Interactions
- **Bookshelf ↔ Scan Flow**: `ScanContextSheet` reads `BookshelfService().cachedBooks` synchronously and refreshes from Supabase so the user can attach a book to a scan in one tap; if the user types a new book manually, `PassageSelectionScreen` triggers `BookshelfService().upsertBook()` to add it to `books` and `user_books` (`currently_reading`).
- **Authentication ↔ Library / Profile / Onboarding**: `AuthService` manages Supabase sessions and profile flags (`has_completed_onboarding`), `AuthProfileButton` reacts to `authStateChanges`, and `LoginScreen` / `ProfileScreen` expose unified sign-in, OTP verification, password reset, and sign-out flows.
- **Theme Service ↔ Root App & Screens**: `ThemeService().themeModeNotifier` drives `MaterialApp.themeMode` in `UnstuckRootApp`, while screens dynamically read `Theme.of(context).colorScheme`.
