# Project Unstuck — Feature-by-Feature Engineering Analysis

This document examines the technically significant features in Project Unstuck, detailing the problem each solves, its end-to-end execution flow, involved files, and engineering nuances.

---

## 1. Camera Capture, Aperture Cropping & On-Device OCR Pipeline

### What It Does
Captures a photograph of a book page inside an adjustable viewfinder aperture (`NARROW: 140px`, `STANDARD: 210px`, `WIDE: 280px`), runs on-device Latin OCR via Google ML Kit, filters recognized text lines to only those inside the on-screen crop aperture, removes duplicate detections, and clusters surviving lines into coherent paragraphs.

### Problem Solved
Raw mobile camera OCR returns every line on a full book page in arbitrary block order—including adjacent columns, headers, footers, page numbers, and text outside the user's intended area. Moreover, camera sensor coordinates frequently differ in orientation and aspect ratio from the Flutter screen preview (`BoxFit.cover`-style `OverflowBox` scaling).

### How It Is Implemented
1. **Normalized Aperture Calculation (`lib/screens/camera_scanner_screen.dart`)**:
   - `_triggerScan()` computes the normalized `(0.0–1.0)` `cropNormalizedRect` from the rendered viewport geometry (`topOffset`, `_apertureHeight`, `frameWidth`, `size`).
   - Reads `_cameraController?.value.deviceOrientation` and maps it to degrees (`0`, `90`, `180`, `270`) via `_deviceOrientationToDegrees()`.
   - Captures a JPEG via `_cameraController!.takePicture()`.
2. **Spatial Normalization & Deduplication (`lib/services/ocr_service.dart`)**:
   - Guards execution to physical mobile platforms (`!kIsWeb && (Platform.isAndroid || Platform.isIOS)`) and verifies `File(imagePath).existsSync()`.
   - Runs `TextRecognizer(script: TextRecognitionScript.latin).processImage(inputImage)` and extracts line + word (`ParsedWord`) bounding boxes, dropping lines shorter than `_minLineChars` (`2`).
   - Sorts lines in reading order with a `_rowBandTolerance` (`12.0px`) Y-band tolerance before comparing `left` X coordinates.
   - Deduplicates overlapping lines emitted across adjacent ML Kit block boundaries using bounding-box Intersection-over-Union (`_iou > 0.6`).
3. **Header-Only Image Dimension Decoding & Rotation-Aware Projection (`lib/services/ocr_service.dart`)**:
   - `_getImageSize()` avoids decoding the full bitmap into memory by reading up to 32 KB from the file header and parsing PNG `IHDR` (bytes `16–23`) or walking JPEG `SOF` markers (`0xC0`–`0xCF`), falling back to `ui.instantiateImageCodec` only for other formats.
   - `_resolveBestRotation()` uses `sensorOrientation ~/ 90` when supplied, or scores all 4 `90°` rotations to find which projects the most line centers inside `cropNormalizedRect`.
   - `_projectLineToScreen()` applies aspect-fill scaling (`max(sw/cw, sh/ch)`) and centering offsets (`offX`, `offY`) matching the live camera `OverflowBox` preview, keeping lines whose vertical overlap with the crop aperture is `>= 0.6` (`60%`) and whose horizontal center lies within `[cropXMin, cropXMax]`.
4. **Adaptive Paragraph Clustering & Hyphenation Repair (`lib/services/paragraph_extractor.dart`)**:
   - `ParagraphExtractor.clusterLinesIntoParagraphs()` computes the page-wide **median** line height (resistant to outlier headings or footnotes), drops lines shorter than `2` chars or shorter than `0.35 * medianHeight`, and breaks paragraphs when `verticalGap > max(prevHeight, medianHeight) * 1.6` or on negative vertical jumps (`< -prevHeight * 0.3`).
   - `_joinLines()` detects end-of-line hyphenation (`current.endsWith('-')`) and rejoins split words seamlessly.
   - `OcrService._selectMiddlePhrase()` auto-selects a sentence in the middle paragraph as the initial target phrase.
5. **CustomPainter Scanning HUD (`lib/screens/camera_scanner_screen.dart`)**:
   - `ViewfinderOverlayPainter` renders a `PathOperation.difference` dimmed vignette with rounded corner brackets.
   - `WordLineScanOverlayPainter` clips strictly to the aperture `RRect` and renders concentric radar rings, a sweeping dual-layer laser beam, animated word pills (using real `ParsedWord` bounding boxes once OCR finishes, or morphed placeholders while waiting), a constellation mesh between adjacent lines, and floating sparkles.

### Technical Significance & Limitations
- **Strengths**: Zero-network on-device OCR, bitmap-free header dimension parsing, IoU deduplication, and median-based adaptive paragraph breaks demonstrate strong geometric and algorithmic problem-solving.
- **Limitations observed in code**: `CameraScannerScreen._triggerScan()` creates a new `OcrService()` instance on each scan without calling `dispose()` on its `TextRecognizer`.

---

## 2. Interactive Phrase Selection & Context Windowing

### What It Does
Displays the OCR-extracted paragraphs in an editorial reader view where the user taps individual sentences/phrases to mark what they are stuck on, toggles multi-phrase selections within a paragraph, and adjusts how much surrounding context (`Off`, `±1`, `±2`) is sent to Gemini AI.

### Problem Solved
A single OCR line often cuts a sentence in half, while sending an entire page dilutes focus. Readers need phrase-level precision paired with configurable surrounding context.

### How It Is Implemented
- **`lib/widgets/text_selection_overlay.dart` (`ScannedTextSelectionOverlay`)**:
  - Splits each `ParsedParagraph.text` into phrases using `RegExp(r'[^.!?;]+[.!?;]*')` and assigns a `globalIndex` to every `_DocPhrase`.
  - Highlights active target phrases in gold tint (`AppColors.accentGold`), surrounding context phrases in subtle translucent white (`alpha: 0.06` / text `alpha: 0.75`), and out-of-window text dimmed (`alpha: 0.25`), with a vertical gold bar rendered beside the paragraph containing the selection.
  - Tapping an unselected phrase replaces the selection; tapping phrases inside an active selection toggles them in/out of `selectedLineIndices` (maintaining at least 1 selected phrase).
- **`lib/models/scanned_passage.dart` (`ScannedPassageSelection`)**:
  - `contextBefore` and `contextAfter` match `targetPhrase` against `allPhrases` (case-insensitive substring/equality matching) and slice up to `contextBeforeCount` / `contextAfterCount` phrases before and after.
  - `fullContextBlock` formats `[PRECEDING CONTEXT]`, `[TARGET STUCK PHRASE]`, and `[FOLLOWING CONTEXT]` sections for the Gemini prompt.
- **`lib/screens/passage_selection_screen.dart`**:
  - `_cycleContextDepth()` cycles `contextBeforeCount` and `contextAfterCount` through `2 -> 0 -> 1 -> 2`.

### Technical Significance & Limitations
- **Caveat in code**: Although `ScannedPassageSelection` docstrings and the UI pill (`Context: ±2 Para`) refer to paragraphs, `contextBefore` and `contextAfter` actually slice `allPhrases` (sentences), not `allParagraphs`. Also, `ScannedTextSelectionOverlay` uses `selection.targetPhrase.contains(allDocPhrases[i].text)`, which can highlight duplicate or short substring sentences elsewhere on the page.

---

## 3. Context-Aware Gemini AI Analysis & Output Parsing

### What It Does
Sends the book title, author, and demarcated passage context block to Google Gemini, receives a formatted 3-section literary explanation, parses it into a `ReadingEntry`, and presents it in `ExplanationSheet` with bookmark and clipboard export actions.

### Problem Solved
LLM responses can vary in formatting (wrapping lines or adding Markdown bolding like `**PLAIN_ENGLISH:**`), and free/mobile API calls face transient 503s, rate limits, timeouts, and OCR garbage input.

### How It Is Implemented
- **`lib/services/gemini_service.dart` (`GeminiService`)**:
  - **Prompt Engineering**: `defaultSystemPrompt` defines the `"Unstuck"` literary/philosophical companion persona, enforces grounding in `[PRECEDING CONTEXT]`/`[FOLLOWING CONTEXT]` without hallucinating missing context, includes an **OCR QUALITY GUARD** that instructs Gemini to return `TAGS: Rescan Needed` rather than fabricating meaning for garbled OCR input, and mandates `PLAIN_ENGLISH:`, `ANALYSIS:`, and `TAGS:` lines.
  - **Low-Variance Config & Model Fallback**: Uses `temperature: 0.2`, `maxOutputTokens: 1024`, a `25s` timeout per request (wrapped in a `30s` outer timeout in `PassageSelectionScreen`), and iterates through `{modelName, 'gemini-1.5-flash', 'gemini-2.0-flash', 'gemini-1.5-flash-8b'}`.
  - **State-Machine Line Parser (`parseGeminiResponse`)**: Uses case-insensitive regexes tolerant of Markdown prefixes (`*`, `**`, `#`) to track `activeField` (`'plain'`, `'analysis'`, `'tags'`) and concatenate multi-line continuations via `StringBuffer`s, stripping Markdown characters from comma-separated tags.
  - **Typed Error Mapping**: Maps `503`/high demand, quota/rate-limit, invalid API key, and socket/timeout errors into user-readable `GeminiServiceException` messages; `PassageSelectionScreen` displays these in a floating `SnackBar` with a `Retry` action rather than saving fake fallback entries.
- **`lib/screens/explanation_sheet.dart` (`ExplanationSheet`)**:
  - Renders both as a modal bottom sheet and full-screen page, showing book/author/chapter metadata, quoted excerpt card (plus optional vocabulary `word` and `phonetic`), Plain English card, Critical Analysis card, thematic tag pills, formatted clipboard copy (`_copyToClipboard()`), and bookmark toggle (`_toggleBookmark()`).

### Technical Significance & Limitations
- **Disconnected personalization**: `GeminiService.analyzePassage()` accepts `UserPreferences? userPrefs` and appends `userPrefs?.toGeminiContext()` to the system instruction, but `PassageSelectionScreen` never passes `userPrefs` into `analyzePassage()`.
- **Fire-and-forget persistence ID mismatch**: `PassageSelectionScreen` calls `_entriesService.saveEntry(...)` without `await`, and passes the local timestamp-ID `ReadingEntry` to `ExplanationSheet`. Toggling the bookmark immediately on a freshly scanned `ExplanationSheet` sends the timestamp ID rather than the Postgres-generated UUID.

---

## 4. Multi-Provider Authentication, OTP Flow & Branded Email Templates

### What It Does
Provides unified Google Sign-In (native Google OAuth → Supabase ID token exchange), Email/Password sign-up & sign-in, in-app 6–8 digit email OTP verification, password reset emails, multi-provider identity inspection, and Guest Mode entry.

### Problem Solved
Prevents duplicate-account confusion between Google OAuth and email/password sign-ups, handles unconfirmed email accounts smoothly inside the mobile UI without relying solely on deep links, and gives clear feedback across online and offline sign-out scenarios.

### How It Is Implemented
- **`lib/services/auth_service.dart` (`AuthService`)**:
  - `signInWithGoogle()` triggers native `GoogleSignIn` with `serverClientId: ApiConfig.googleWebClientId` and exchanges `idToken`/`accessToken` via `client.auth.signInWithIdToken(provider: OAuthProvider.google, ...)`.
  - `signUpWithEmailPassword()` checks `public.profiles` for an existing email AND inspects `response.user?.identities?.isEmpty` (Supabase's email-enumeration defense) to surface an actionable message if the user previously registered with Google.
  - `verifyEmailOtp()` and `resendSignupOtp()` support 6-to-8 digit email OTP tokens (`OtpType.signup`).
  - `hasGoogleAuth(User?)`, `hasEmailAuth(User?)`, and `isGoogleUser(User?)` inspect `appMetadata['provider']`, `appMetadata['providers']`, and `user.identities` so `ProfileScreen` and `AuthProfileButton` can display linked auth badges and disable/hide password reset for Google-only users.
  - `signOut()` signs out of both `GoogleSignIn` (2s timeout) and `Supabase` (3s timeout with fallback to `SignOutScope.local` when offline).
- **`lib/screens/login_screen.dart` (`LoginScreen`)**:
  - Granular loading flags (`_isEmailLoading`, `_isGoogleLoading`, `_isOtpSubmitting`, `_isResendingOtp`), centralized `_formatAuthError()`, mode switcher (`Sign In` / `Create Account`), OTP verification sub-view with `30s` resend countdown timer and auto-submit at 8 digits, plus `Explore as Guest`.
- **`supabase/email_templates/*.html`**:
  - Six bespoke dark-theme HTML templates (`confirm_sign_up.html`, `reset_password.html`, `magic_link_or_otp.html`, `invite_user.html`, `change_email_address.html`, `reauthentication.html`) styled to match `AppColors.background` (`#131315`) and `AppColors.accentGold` (`#E5A93C`).

---

## 5. Supabase Data Persistence, Bookshelf & Reading Library

### What It Does
Persists user profiles, reading preferences, books, bookshelf statuses, and scanned AI explanations in PostgreSQL with Row Level Security, and exposes paginated search and filtering in the app.

### How It Is Implemented
- **Database Schema (`supabase/migrations/20260827000000_initial_schema.sql`, `20260909000000_user_preferences.sql`)**:
  - 9 RLS-protected tables, custom enums (`reading_status_enum`, `entry_type_enum`), `pg_trgm` GIN indexes for fast `ILIKE` search on book titles/authors and reading entry content/analysis, `handle_new_user()` trigger on `auth.users`, and `set_updated_at()` triggers.
- **Pre-Scan Context & Bookshelf Integration (`lib/models/scan_context.dart`, `lib/screens/scan/scan_context_sheet.dart`, `lib/services/bookshelf_service.dart`, `lib/screens/bookshelf_screen.dart`)**:
  - Uses a Dart 3 `sealed class ScanContext` (`BookScanContext` | `QuickScanContext`) for exhaustive pattern matching.
  - `BookshelfService` maintains `_cachedBooks` in memory and updates it in place on `upsertBook()`, `updateStatus()`, and `removeBook()`. `upsertBook()` searches `books` case-insensitively (`ilike`) before inserting a custom unverified book (`is_verified: false`), then upserts `user_books` on conflict `(user_id, book_id)`.
- **Library Search & Pagination (`lib/screens/library_screen.dart`, `lib/services/reading_entries_service.dart`)**:
  - `LibraryScreen` paginates with `pageSize = 20` (triggered 200px before scroll end), debounces search input (`250ms` `Timer`), filters client-side by `EntryType` (`All`, `Quotes`, `Vocabulary`, `Notes`) with live counts in a custom `_CategoryFilterBar`, and renders a vertical reading-progress bar along the left edge.

### Technical Significance & Limitations
- **Tags not persisted on save**: `ReadingEntriesService.saveEntry()` inserts into `reading_entries` only; it does not write to `tags` or `reading_entry_tags`, so newly saved entries lose their Gemini tags when fetched back from Supabase.
- **`ProfileScreen` books query bug**: `ProfileScreen._loadData()` queries `.from('books').select('id').eq('user_id', userId)`, whereas `public.books` uses `created_by` (and shelf books live in `user_books`).
- **`dnf` shelf gap**: `BookshelfScreen` allows moving a book to `ReadingStatus.dnf` ("Did Not Finish"), which hides it because only `currentlyReading`, `wantToRead`, and `completed` shelves are rendered.

---

## 6. Adaptive UI, Theming, Onboarding & Connectivity Resilience

### What It Does
Delivers a cohesive dark/light literary design system, responsive mobile/tablet/desktop navigation, a 5-step skippable onboarding wizard, and network reachability monitoring.

### How It Is Implemented
- **Design System & Dynamic Theming (`lib/theme/`, `lib/services/theme_service.dart`)**:
  - `AppTheme` defines both `darkTheme` (charcoal `#131315`, champagne gold `#E5A93C` / `#EEE3D2`) and `lightTheme` (warm parchment `#FBF8F2`, dark ink `#1F1D19`), pairing `Playfair Display` and `Inter` via `google_fonts`.
  - `ThemeService` persists `ThemeMode` (`dark`, `light`, `system`) in `SharedPreferences` and drives `MaterialApp.themeMode` via `ValueNotifier<ThemeMode>`.
- **Responsive Navigation (`lib/widgets/responsive_navigation.dart`)**:
  - `< 600px`: Floating `BackdropFilter`-blurred pill navigation bar with 5 equal `Expanded` slots and a centered gold `Scan` medallion.
  - `600–899px`: Compact `NavigationRail`; `>= 900px`: Extended `NavigationRail` (`220px`) with a top `Scan` CTA.
- **Onboarding Wizard (`lib/screens/onboarding/preference_onboarding_screen.dart`)**:
  - 5-step `PageView` (`Genres`, `Age Range`, `Reader Personality`, `Preferred Language`, `Reading Duration`) with animated progress bar, per-step `Skip`, and Supabase persistence across `user_preferences`, `user_genres`, and `profiles.has_completed_onboarding`.
- **Connectivity Service (`lib/services/connectivity_service.dart`, `lib/screens/offline_screen.dart`)**:
  - Combines `connectivity_plus` interface events with real DNS socket reachability checks (`google.com` and `one.one.one.one` with `3500ms` timeout) and exposes `@visibleForTesting` `reachabilityChecker` / `connectivityChecker` hooks.
  - `OfflineScreen` subscribes to `onConnectivityChanged` and auto-pops with `true` when internet returns. *(Note: `ConnectivityBanner` is implemented and unit-tested, but currently unmounted in `lib/app.dart`.)*
