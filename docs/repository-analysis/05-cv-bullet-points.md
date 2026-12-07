# Project Unstuck — CV Project Descriptions & Bullet Points

> **Accuracy Note**: All bullet points below are strictly grounded in verified source code in this repository. No unverified user counts, latency percentages, accuracy benchmarks, or revenue metrics are included. Ensure you review each bullet and keep only those corresponding to work you can personally explain and defend in an interview.

---

## 1. Project Descriptions (for CV / Portfolio / LinkedIn)

### Full Project Description
- **Project Name**: **Unstuck — AI Reading Companion**
- **One-Line Overview**: A Flutter mobile reading companion that turns physical book camera scans into context-aware literary explanations powered by on-device OCR, Google Gemini AI, and Supabase.
- **Problem Addressed**: Readers of dense philosophical, academic, or classic literary texts often lose comprehension on difficult phrases, yet dictionary lookups and manual AI prompts strip away surrounding page context, book metadata, and long-term note organization.
- **Main Capabilities**:
  - Live camera viewfinder with an adjustable crop aperture and real-time `CustomPainter` scanning overlay.
  - On-device Latin OCR (`google_mlkit_text_recognition`) with rotation-aware coordinate projection, IoU line deduplication, and adaptive paragraph clustering.
  - Interactive phrase and surrounding-context selection feeding structured Google Gemini AI prompts (`PLAIN_ENGLISH`, `ANALYSIS`, `TAGS`).
  - Multi-provider Supabase authentication (Google OAuth ID token exchange, email/password, 6–8 digit email OTP, password reset, guest mode) and 5-step reader preference onboarding.
  - Cloud-synced Reading Library (paginated search, type filtering, bookmarking) and 3-shelf Bookshelf tracker backed by PostgreSQL with Row Level Security.
  - Dual dark/light Material 3 themes and responsive mobile/tablet/desktop navigation.
- **Technologies Used**: Flutter, Dart 3 (`sealed` classes, pattern matching, records), Google ML Kit Text Recognition, Google Generative AI (`google_generative_ai`), Supabase (`supabase_flutter`, PostgreSQL, RLS, `pg_trgm`), Google Sign-In, `camera`, `connectivity_plus`, `shared_preferences`, `flutter_dotenv`, `flutter_bloc`/`equatable` (in-progress architecture layer), `flutter_test`.

### Compact CV Projects Section Version
**Unstuck — AI Reading Companion** | *Flutter, Dart, Google ML Kit OCR, Gemini AI, Supabase, PostgreSQL*
Cross-platform Flutter app that captures physical book passages via an adjustable camera aperture, clusters OCR text into structured paragraphs on-device, and generates context-aware plain-English translations and literary analyses using Google Gemini, synced with a Supabase PostgreSQL library and bookshelf.

---

## 2. CV Bullet Point Variations

### A. Technical CV Version
*(Focuses on architecture, implementation details, integrations, algorithms, and engineering complexity)*

- Engineered an on-device OCR pipeline in Dart using `google_mlkit_text_recognition` and `camera`, implementing sensor-rotation-aware coordinate projection, bounding-box IoU deduplication, header-only JPEG/PNG dimension parsing, and median-line-height adaptive paragraph clustering with end-of-line hyphenation repair.
- Integrated Google Gemini (`google_generative_ai`) with structured system prompts, an OCR-noise guard, multi-model fallback (`gemini-1.5-flash`, `gemini-2.0-flash`, `gemini-1.5-flash-8b`), a state-machine line parser for Markdown-tolerant output extraction, and typed exception handling with retry support.
- Designed and integrated a Supabase PostgreSQL backend featuring 9 Row-Level-Security-protected tables, `pg_trgm` GIN trigram search indexes, PL/pgSQL triggers (`handle_new_user`, `set_updated_at`), and paginated/debounced queries via `supabase_flutter`.
- Implemented multi-flow authentication combining native Google Sign-In ID-token exchange (`google_sign_in`), email/password registration, in-app 6–8 digit OTP verification with resend timers, duplicate-account detection across OAuth/email providers, and offline-resilient sign-out fallback.
- Built a custom camera scanning overlay using Flutter `CustomPainter` (`PathOperation.difference` aperture masking, radar/laser animations, and live OCR word-pill rendering) alongside an interactive phrase-selection reader (`ScannedTextSelectionOverlay`).
- Developed a dual dark/light Material 3 design system (`Playfair Display` + `Inter`) persisted via `SharedPreferences` and a responsive navigation shell (`ResponsiveNavigation`) adapting between a blurred mobile bottom pill bar and tablet/desktop `NavigationRail`.
- Implemented real-internet reachability monitoring (`ConnectivityService`) combining `connectivity_plus` interface streams with DNS socket probing and injectable test hooks (`@visibleForTesting`), alongside 13 unit and widget test suites covering parsing, models, services, and screens.
- Initiated a feature-first Clean Architecture refactor introducing `AppContainer` dependency injection, `AppRouter`, repository abstractions, use cases, and `flutter_bloc` Cubits with sealed `Equatable` states. *(Use only if you also highlight it as an ongoing migration.)*

---

### B. Impact-Oriented CV Version
*(Focuses on product functionality, user problems solved, reliability, and workflow outcomes)*

- Built an end-to-end camera-to-AI reading assistant in Flutter that eliminates manual typing by letting readers scan physical book pages, isolate the exact confusing phrase with surrounding context, and receive instant plain-English translations and literary analyses.
- Improved OCR text cleanliness and reading order on complex book layouts by filtering out-of-aperture text, removing duplicate ML Kit block detections, and reconstructing split hyphenated words into readable paragraphs.
- Reduced friction across reading sessions by connecting scans directly to a pre-scan book context picker (`ScanContextSheet`) with cached bookshelf lookup, automatically cataloging newly entered books and saving insights to a searchable personal reading library.
- Streamlined onboarding and account security with a unified login experience supporting one-tap Google Sign-In, email/password with in-app OTP verification, guest exploration, and a 5-step skippable reading preference wizard.
- Prevented silent AI failures and poor user feedback during network/API disruptions by adding an OCR quality guard prompt, typed Gemini error messages with one-tap retry, and a live DNS-verified connectivity check with offline recovery UI.
- Delivered an editorial, distraction-free reading experience across screen sizes with custom light/dark parchment themes, responsive mobile/desktop navigation, and formatted clipboard export for sharing or study notes.

---

### C. Concise CV Version (Strongest 3–5 Bullets)
*(Optimized for a 1-page Software Developer / Flutter Developer CV)*

1. **Engineered an on-device camera OCR & paragraph-extraction pipeline** in Flutter (`camera`, `google_mlkit_text_recognition`) featuring rotation-aware aperture cropping, bounding-box IoU deduplication, header-only image dimension parsing, and adaptive paragraph clustering with hyphenation repair.
2. **Integrated Google Gemini AI (`google_generative_ai`)** with context-windowed prompt construction, an OCR-noise guard, multi-model fallback, and a resilient state-machine parser to turn dense literary excerpts into plain-English meanings, contextual analyses, and thematic tags.
3. **Architected a Supabase PostgreSQL backend & multi-provider auth flow** with 9 RLS-secured tables, `pg_trgm` trigram search indexes, PL/pgSQL triggers, Google OAuth token exchange, email/password + 6–8 digit OTP verification, and paginated library/bookshelf syncing.
4. **Crafted a responsive Material 3 editorial UI** featuring `CustomPainter` viewfinder animations, an interactive phrase-and-context selector, persistent dark/light theming (`SharedPreferences`), and unit/widget tests across models, services, and screens (`flutter_test`).

---

## 3. Keyword Checklist (ATS-Friendly & Source-Verified)

- **Mobile / Cross-Platform**: Flutter, Dart 3, Material 3, `CustomPainter`, Responsive UI (`NavigationRail`, `IndexedStack`), Android Gradle Kotlin DSL.
- **AI / ML**: Google Gemini (`google_generative_ai`), Prompt Engineering, On-Device OCR (`google_mlkit_text_recognition`), Computer Vision Geometry (IoU, Coordinate Projection).
- **Backend & Auth**: Supabase (`supabase_flutter`), PostgreSQL, Row Level Security (RLS), `pg_trgm` GIN Indexing, PL/pgSQL Triggers, Google Sign-In (`google_sign_in`), OAuth 2.0 ID Tokens, Email OTP.
- **Engineering Practices**: Clean Architecture / Repository Pattern, `flutter_bloc` (Cubit), `ValueNotifier` / `StreamBuilder`, Debounced Pagination, Unit & Widget Testing (`flutter_test`).
