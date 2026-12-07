# Project Unstuck — Technical Interview Preparation

This guide prepares you to explain Project Unstuck clearly and defend architectural decisions, algorithmic details, and trade-offs honestly using exact evidence from the codebase.

---

## 1. Most Impressive Technical Decisions

1. **Crop-Aperture Coordinate Projection Without Bitmap Cropping (`OcrService`)**:
   - Rather than cropping and re-encoding the captured JPEG on disk before OCR, `CameraScannerScreen` passes a normalized `[0..1]` `cropNormalizedRect` and `deviceOrientation` to `OcrService.processImage()`, which parses only the image header (PNG `IHDR` / JPEG `SOF` markers in up to 32 KB) to get dimensions, projects ML Kit bounding boxes into screen space using the exact aspect-fill math of the preview (`OverflowBox`), and filters lines with `>= 60%` vertical overlap.
2. **Adaptive, Median-Based Paragraph Clustering (`ParagraphExtractor`)**:
   - Uses the page-wide **median** line height instead of a fixed pixel threshold or arithmetic mean so headings and footnotes do not skew body-text spacing, pairs it with a `1.6x` vertical gap rule and `0.35x` noise height filter, and rejoins end-of-line hyphenated words.
3. **Structured Prompting + State-Machine Parsing + OCR Noise Guard (`GeminiService`)**:
   - Uses low `temperature` (`0.2`), explicit `[PRECEDING CONTEXT]` / `[TARGET STUCK PHRASE]` / `[FOLLOWING CONTEXT]` delimiters, an instruction telling Gemini to return `TAGS: Rescan Needed` rather than hallucinate on garbled OCR, and a stateful line parser resilient to wrapped lines and Markdown formatting.
4. **Honest Error Handling Over Silent Fake Fallbacks (`GeminiService` + `PassageSelectionScreen`)**:
   - Commit `b6acb30` / `de604ef` replaced silent mock fallback summaries with `GeminiServiceException` and a floating retry `SnackBar`, avoiding polluting the user's Supabase library with fake AI output.
5. **True Reachability Verification (`ConnectivityService`)**:
   - Instead of trusting `connectivity_plus` alone (which only reports interface type like Wi-Fi with no internet), `ConnectivityService` follows up with a DNS lookup (`google.com` / `one.one.one.one` with 3.5s timeout) and injects `@visibleForTesting` probes for deterministic unit tests.

---

## 2. Most Complex Features to Explain Step-by-Step

1. **End-to-End Scan → OCR → Selection → Gemini Flow**:
   - `MainHomeScreen._openScanFlow()` → `ScanContextSheet.show()` (returns sealed `ScanContext`: `BookScanContext` or `QuickScanContext`) → `CameraScannerScreen` (`takePicture()`, `cropNormalizedRect`, `sensorOrientation`) → `OcrService.processImage()` (ML Kit → spatial sort with 12px Y-band → IoU `> 0.6` deduplication → rotation projection & crop filter → `ParagraphExtractor.clusterLinesIntoParagraphs()`) → `PassageSelectionScreen` (`ScannedTextSelectionOverlay` phrase tap & context depth `0/1/2`) → `GeminiService.analyzePassage()` → `ExplanationSheet.show()`.
2. **Multi-Provider Auth & Duplicate Identity Prevention**:
   - Native `GoogleSignIn` obtains `idToken` + `accessToken` and exchanges them with Supabase `signInWithIdToken`.
   - Email sign-up proactively checks `public.profiles` and `response.user?.identities?.isEmpty` to guide users who already have a Google-linked account, supports 6–8 digit OTP verification with resend cooldown, and detects linked providers across `appMetadata` and `identities` for `ProfileScreen`.

---

## 3. Architectural Choices & Weaknesses an Interviewer Will Probe

Be ready to discuss these candidly—owning known trade-offs demonstrates senior engineering maturity:

1. **Hybrid Architecture (Singleton Services vs. `flutter_bloc` Cubits)**:
   - *Reality in code*: `UnstuckRootApp` provides `AppContainer` repositories and 5 Cubits, and `MainHomeScreen` renders `LibraryView`/`BookshelfView`/`ProfileView`, but those views simply wrap the original `StatefulWidget` screens (`LibraryScreen`, `BookshelfScreen`, `ProfileScreen`), which still call singleton services directly.
   - *How to frame it*: Explain that the app started as a rapid service-backed MVP and a feature-first Clean Architecture + Cubit layer (`lib/features/`) was introduced incrementally; the next step is migrating UI state (`_loadEntries`, `_loadBooks`, `_loadData`) out of `StatefulWidget`s into `BlocBuilder`/`BlocListener` and removing the redundant `BlocProvider` wrappers in `*Page` vs. `UnstuckRootApp`.
2. **Client-Side Gemini API Key & Bundled `.env` Asset**:
   - *Reality in code*: `.env` is listed under `flutter.assets` in `pubspec.yaml`, and `GeminiService` calls Google Gemini directly from the mobile app.
   - *How to frame it*: Great for rapid prototyping and direct client latency, but in production an extracted APK asset exposes `GEMINI_API_KEY`. Moving Gemini calls behind a Supabase Edge Function (authenticated by the user's Supabase JWT, with rate limiting and secret storage) would close that security gap.
3. **Fire-and-Forget Save & Tag Persistence Gap**:
   - *Reality in code*: `PassageSelectionScreen` fires `_entriesService.saveEntry()` without `await`ing the returned DB UUID and does not persist `entry.tags` into `tags` / `reading_entry_tags`.
   - *How to frame it*: Explain that awaiting `saveEntry()` (or saving inside `LibraryCubit`), passing the persisted `ReadingEntry` (with server UUID) to `ExplanationSheet`, and implementing a transactional/RPC tag upsert would prevent bookmarking mismatches and missing tags on reload.
4. **Disconnected `UserPreferences` & Unmounted `ConnectivityBanner`**:
   - *Reality in code*: `UserPreferences.toGeminiContext()` is implemented and supported by `GeminiService.analyzePassage(userPrefs: ...)`, but `PassageSelectionScreen` does not pass it yet; similarly `ConnectivityBanner` was omitted when `UnstuckRootApp` replaced the old `MaterialApp` builder.

---

## 4. Likely Interview Questions & Source-Grounded Answers

### Q1: Why did you filter OCR lines after running ML Kit instead of cropping the image file on disk first?
**Suggested Answer**:
- Cropping and re-encoding a high-resolution camera JPEG on every scan adds disk I/O, memory allocation, and latency, and if the user slightly misaligns the crop, the surrounding context is gone.
- Instead, in `OcrService.processImage()`, we read only the JPEG `SOF` / PNG `IHDR` header bytes (first 32 KB in `_getImageSize()`) to obtain image dimensions without decoding the bitmap, project ML Kit's line bounding boxes into normalized screen coordinates using the exact aspect-fill math of `CameraPreview`, and retain lines overlapping the normalized aperture by at least 60% (`_cropOverlapThreshold = 0.6`).
- We also deduplicate adjacent block overlaps via bounding-box IoU (`> 0.6`) and sort lines using a `12px` row-band tolerance before passing them to `ParagraphExtractor`.

### Q2: How does your paragraph extraction handle varying font sizes, headings, or skewed pages?
**Suggested Answer**:
- In `ParagraphExtractor.clusterLinesIntoParagraphs()`, we first sort lines with a `15px` Y-band tolerance to tolerate slight camera tilt.
- Rather than using a fixed pixel gap or the mean line height (which gets skewed by large chapter titles or tiny footnotes), we compute the **median line height** across the page.
- Lines shorter than 2 characters or shorter than `0.35 * medianHeight` are dropped as noise, and a new paragraph starts when the vertical gap exceeds `1.6 * max(prevLineHeight, medianHeight)` or jumps upward (`< -prevHeight * 0.3`). `_joinLines()` also strips trailing `-` hyphens to rejoin split words across lines.

### Q3: How do you ensure Gemini returns reliable, parseable responses instead of free-form prose or hallucinations on bad scans?
**Suggested Answer**:
- First, `GeminiService` sets `temperature: 0.2` and `maxOutputTokens: 1024` for deterministic explanations and enough headroom so responses aren't truncated.
- Second, `defaultSystemPrompt` includes an **OCR QUALITY GUARD** instructing Gemini to output `TAGS: Rescan Needed` if the target phrase looks like garbled OCR noise, and strictly enforces `PLAIN_ENGLISH:`, `ANALYSIS:`, and `TAGS:` lines grounded in `[PRECEDING CONTEXT]` and `[FOLLOWING CONTEXT]`.
- Third, `parseGeminiResponse()` uses a state-machine line parser with Markdown-tolerant regexes so multi-line explanations or bolded headers (`**PLAIN_ENGLISH:**`) still parse cleanly. If all candidate models (`gemini-1.5-flash`, `gemini-2.0-flash`, `gemini-1.5-flash-8b`) fail, `GeminiService` throws a typed `GeminiServiceException` mapped to actionable messages, which `PassageSelectionScreen` surfaces with a `Retry` button.

### Q4: How did you structure your Supabase database and handle search and security?
**Suggested Answer**:
- In `supabase/migrations/`, the schema models `profiles`, `genres`, `user_genres`, `books`, `book_genres`, `user_books`, `tags`, `reading_entries`, `reading_entry_tags`, and `user_preferences`, with custom Postgres enums (`reading_status_enum`, `entry_type_enum`).
- Every table has Row Level Security (RLS) enabled—user-owned tables (`user_books`, `reading_entries`, `user_preferences`, `user_genres`) enforce `auth.uid() = user_id`, while `reading_entry_tags` checks ownership via an `EXISTS` subquery on `reading_entries`.
- For search, we enabled `pg_trgm` and added GIN trigram indexes on `(title || ' ' || author)` in `books` and `(target_content || ' ' || analysis)` in `reading_entries`, paired with `LibraryScreen`'s 250ms debounced `ilike` queries and `range`-based pagination (`pageSize = 20`).

### Q5: How do you handle authentication edge cases like Google vs. Email accounts or offline sign-out?
**Suggested Answer**:
- On Android, `AuthService.signInWithGoogle()` uses `GoogleSignIn` with `serverClientId: ApiConfig.googleWebClientId` and exchanges the resulting `idToken` and `accessToken` with Supabase via `signInWithIdToken`.
- On email sign-up, `AuthService` checks `profiles` and Supabase's empty-`identities` enumeration-defense response so users who already registered with Google get a clear prompt instead of silent confusion. Unconfirmed accounts transition smoothly into an in-app 6–8 digit OTP verification screen with a 30s resend timer.
- On sign-out, `AuthService.signOut()` wraps `googleSignIn.signOut()` (2s timeout) and `supabase.auth.signOut()` (3s timeout), automatically falling back to `SignOutScope.local` if the device is offline.

### Q6: If you had another sprint on this project, what would you fix or refactor first?
**Suggested Answer** (referencing real findings from `07-code-quality-review.md`):
1. Complete the migration from singleton-calling `StatefulWidget` screens to the `lib/features/` Cubits and remove unused placeholder/legacy files (`SavedHistoryScreen`, `_AuthModalSheet`).
2. Move Gemini API calls behind a Supabase Edge Function so `GEMINI_API_KEY` is not bundled in `.env` assets, and fix `ProfileScreen._loadData()` querying `books.user_id` instead of `user_books.user_id` / `books.created_by`.
3. Await `ReadingEntriesService.saveEntry()` before opening `ExplanationSheet` (so bookmarks use the real DB UUID) and persist Gemini tags into `tags` + `reading_entry_tags`.
4. Wire `AuthService.fetchUserPreferences()` into `PassageSelectionScreen` → `GeminiService.analyzePassage(userPrefs: ...)` and re-attach `ConnectivityBanner` in `UnstuckRootApp`.
