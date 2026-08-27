# Unstuck — AI Reading Companion

An intelligent, cross-platform Flutter application designed to assist readers through dense, obscure, or complex literary and philosophical texts using **on-device OCR text scanning** and **Google Gemini AI context analysis**.

---

## 🌟 Key Features

- 📸 **Camera OCR & Crop Aperture**: Capture book pages directly using an integrated camera aperture powered by `google_mlkit_text_recognition`.
- 🧩 **Spatial Paragraph & Context Selection**: Automatically clusters scanned text into structured paragraphs while letting readers adjust preceding and following context windows around target phrases.
- 🧠 **Google Gemini AI Explanations**: Uses `google_generative_ai` (Gemini 1.5 Flash / Pro) to generate three-part insights:
  - **Plain English Translation**: Translates archaic, academic, or dense prose into modern, accessible English.
  - **Literary & Philosophical Analysis**: Deconstructs authorial intent, logical flow, and subtle nuances.
  - **Thematic Tagging**: Automatically classifies passages with relevant tags (*e.g., Stoicism, Moral Philosophy, Epistemology*).
- 📚 **Saved History & Library**: Browse, search, filter, and bookmark previously scanned entries for quick reference and study sessions.
- 📱💻 **Responsive Master-Detail UI**: Supports both mobile single-view navigation and desktop/tablet split-screen master-detail layouts, featuring a custom dark theme (`AppTheme`).

---

## 🏗️ Project Architecture

```
lib/
├── config/
│   └── api_config.dart          # Environment configuration & API key loader
├── models/
│   ├── reading_entry.dart       # Model for analyzed passages & saved entries
│   └── scanned_passage.dart     # Data structures for OCR lines, paragraphs, & selections
├── screens/
│   ├── camera_scanner_screen.dart   # Camera view finder & crop aperture
│   ├── passage_selection_screen.dart# Interactive target phrase & context selector
│   ├── explanation_sheet.dart       # AI insights view (Plain English, Analysis, Tags)
│   ├── saved_history_screen.dart    # Saved library & bookmarks manager
│   └── splash_screen.dart           # App entry splash screen
├── services/
│   ├── gemini_service.dart      # Gemini AI API caller & fallback handler
│   ├── ocr_service.dart         # Google ML Kit text recognition & crop filtering
│   └── paragraph_extractor.dart  # Spatial clustering of OCR text lines into paragraphs
├── theme/
│   └── app_theme.dart           # Custom dark theme configuration
└── widgets/
    └── responsive_navigation.dart # Adaptive layout navigation bar & rail
```

---

## 🛠️ Tech Stack & Dependencies

- **Framework**: Flutter SDK (Dart `^3.12.2`)
- **AI Model**: Google Generative AI (`google_generative_ai: ^0.4.7`)
- **Text Recognition**: Google ML Kit Text Recognition (`google_mlkit_text_recognition: ^0.16.0`)
- **Camera & Hardware**: `camera: ^0.12.0+2`, `permission_handler: ^12.0.3`
- **UI & Utilities**: `google_fonts: ^8.2.0`, `flutter_svg: ^2.0.10+1`, `path_provider: ^2.1.6`

---

## 🚀 Getting Started

### Prerequisites

- [Flutter SDK](https://docs.flutter.dev/get-started/install) (version `>= 3.12.2`)
- Android Studio / VS Code with Flutter extension
- Android or iOS device / emulator (camera features require physical device or emulator support)

### Installation

1. **Clone the Repository**:
   ```bash
   git clone https://github.com/Subashh-Chaudhary/unstuck.git
   cd unstuck
   ```

2. **Install Dependencies**:
   ```bash
   flutter pub get
   ```

3. **Configure Environment Variables**:
   Create or edit the `.env` file in the root directory and add your Google Gemini API Key:
   ```env
   GEMINI_API_KEY=your_google_gemini_api_key_here
   ```

4. **Run the Application**:
   ```bash
   flutter run
   ```

---

## 🧪 Testing

Run the automated test suite covering OCR paragraph extraction, Gemini AI response formatting, and UI widgets:

```bash
flutter test
```

---

## 📖 Usage Flow

1. **Scan**: Open the camera scanner, position the target text inside the aperture, and capture the page.
2. **Select**: Fine-tune the target phrase you are stuck on and adjust surrounding context lines.
3. **Analyze**: Receive instant plain English translations, deep contextual analysis, and thematic tags powered by Gemini AI.
4. **Save & Review**: Bookmark important entries to your reading history library for future review.

