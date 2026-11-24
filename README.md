# Resumind AI — Mobile App (Flutter)

**Analyze, Optimize, and Build High-Impact Resumes with AI.**

Resumind AI is a production-ready Flutter mobile application connected to the live Resumind AI backend (`https://resumind-iota-eight.vercel.app/api/v1`). It pairs an evidence-backed **100-point AI ATS Resume Analyzer** with a real-time **A4 Vector Resume Builder Studio** featuring 5 customizable templates and an authentic **AI Resume Coach**.

---

## Key Features

- **100-Point AI ATS Resume Analyzer**: Upload `PDF`, `DOCX`, or `TXT` files (parsed locally on-device) or paste resume text for a 6-category rubric breakdown, missing keyword gap analysis, severity-ranked issues, and one-tap bullet rewrites.
- **A4 Resume Builder Studio**: Real-time proportional A4 preview (`794×1123`) across 5 recruiter-tested templates (**Modern**, **Classic**, **Minimal**, **Executive**, **Creative**) with 8 curated accent swatches and an unlimited custom hex color picker.
- **Selectable-Text Vector PDF Export**: Generates genuine vector A4 PDFs (never screenshots) ready for ATS parsers and instant sharing.
- **Truthful AI Coach**: Proposes executive summary and impact-bullet upgrades plus targeted follow-up questions without fabricating credentials or metrics.
- **Weekly Fair-Use Quota**: 10 new resume builds and 10 AI ATS analyses per week per account, with unlimited editing and PDF exports of saved resumes.

---

## Dependencies & Packages

All Flutter packages are declared in [`pubspec.yaml`](./pubspec.yaml) and documented with their purpose in [`DEPENDENCIES.md`](./DEPENDENCIES.md).

| Package | Version | Purpose |
| :--- | :--- | :--- |
| `provider` | `^6.1.2` | State management (`AuthProvider` & quota sync) |
| `http` | `^1.2.2` | REST client for `/api/v1` endpoints |
| `shared_preferences` | `^2.3.2` | Local JWT & user profile persistence |
| `google_fonts` | `^6.2.1` | Inter & Merriweather typography |
| `file_picker` | `^8.1.2` | Native PDF / DOCX / TXT file selection |
| `syncfusion_flutter_pdf` | `^28.2.12` | Local PDF text extraction |
| `archive` & `xml` | `^3.6.1` / `^6.5.0` | Local DOCX text extraction |
| `pdf` & `printing` | `^3.11.1` / `^5.13.4` | Selectable-text vector A4 PDF compilation & sharing |
| `flutter_colorpicker` | `^1.1.0` | Custom hex accent shade picker |
| `url_launcher` | `^6.3.1` | External links |
| `intl` | `^0.20.2` | Date & quota reset formatting |
| `cupertino_icons` | `^1.0.8` | Icon support |

---

## Getting Started

```bash
# 1. Install dependencies
flutter pub get

# 2. Run static analysis & tests
flutter analyze
flutter test

# 3. Run on a connected device or emulator
flutter run

# 4. Build an installable APK
flutter build apk --release
```
