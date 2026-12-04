# Resumind AI — Flutter Package Dependencies (v2.0)

This file lists every package dependency required by the **Resumind AI v2.0** Flutter mobile application (as declared in [`pubspec.yaml`](./pubspec.yaml)).

> **Quick Install:** Run `flutter pub get` from the project root to download and link all packages below.

---

## Environment Requirements

| Requirement | Version Constraint |
| :--- | :--- |
| **Flutter SDK** | Stable (Material 3 enabled) |
| **Dart SDK** | `^3.10.0` |

---

## Production Dependencies (`dependencies`)

| Package Name | Version | Category | Purpose in Resumind AI |
| :--- | :--- | :--- | :--- |
| `flutter` | `sdk: flutter` | Core SDK | Flutter framework & Material 3 widgets |
| `cupertino_icons` | `^1.0.8` | UI Icons | iOS-style Cupertino icon glyphs |
| `provider` | `^6.1.2` | State Management | Reactive `AuthProvider` state, role checks & 4-quota weekly sync |
| `http` | `^1.2.2` | Networking | REST API client for `https://resumind-iota-eight.vercel.app/api/v1` (configurable via `--dart-define=API_BASE_URL`) |
| `flutter_secure_storage` | `^9.2.2` | Secure Storage | Hardware-backed Keystore/Keychain persistence for JWT session tokens |
| `shared_preferences` | `^2.3.2` | Local Storage | Cached user profile, onboarding state & automatic legacy token migration |
| `google_fonts` | `^6.2.1` | Typography | Inter & Merriweather typography for app UI, resume templates & cover letters |
| `file_picker` | `^8.1.2` | File I/O | Native file picker for PDF, DOCX, and TXT uploads across Analyzer, Builder AI Import & Cover Letter Studio |
| `syncfusion_flutter_pdf` | `^28.2.12` | Document Parsing | On-device text extraction from uploaded PDF resumes |
| `archive` | `^3.6.1` | Document Parsing | Unzips `.docx` archives in memory for local DOCX text extraction |
| `xml` | `^6.5.0` | Document Parsing | Parses `word/document.xml` paragraphs inside `.docx` files |
| `pdf` | `^3.11.1` | PDF Generation | Compiles selectable-text vector A4 PDFs across all 5 Resume & 3 Cover Letter templates |
| `printing` | `^5.13.4` | PDF Export & Share | Native PDF share sheet, print preview, and PDF font embedding |
| `share_plus` | `^10.1.2` | Export & Sharing | Exports and shares portable JSON account data snapshots (`/profile/export`) |
| `path_provider` | `^2.1.5` | File Storage | Temporary file staging for account data export & share sheets |
| `flutter_colorpicker` | `^1.1.0` | Color Studio | Interactive HSV custom shade picker for Resume & Cover Letter accent colors |
| `url_launcher` | `^6.3.1` | Deep Linking | Opens external job application URLs, developer portfolio & legal resources |
| `intl` | `^0.20.2` | Formatting | Formats dates, timestamps, and live weekly quota reset schedules |

---

## Development & Testing Dependencies (`dev_dependencies`)

| Package Name | Version | Purpose |
| :--- | :--- | :--- |
| `flutter_test` | `sdk: flutter` | Widget & unit test runner (`test/widget_test.dart`) |
| `flutter_lints` | `^6.0.0` | Official Dart & Flutter static analysis lint rules (`analysis_options.yaml`) |

---

## Verification & Build Commands

```bash
# 1. Fetch all exact dependencies listed in pubspec.yaml
flutter pub get

# 2. Verify dependency tree
flutter pub deps

# 3. Run static analysis & unit/widget test suite
flutter analyze
flutter test

# 4. Build signed release Android APK (v2.0.0)
flutter build apk --release
```
