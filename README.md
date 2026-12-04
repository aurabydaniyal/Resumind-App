# Resumind AI v2.0 — Mobile App (Flutter)

**Analyze, Optimize, Match, and Build High-Impact Careers with AI.**

Resumind AI v2.0 is a production-ready Flutter mobile application connected to the live Resumind AI backend (`https://resumind-iota-eight.vercel.app/api/v1`), built in a signature **Pure Black, Crisp White & Electric Blue** dark aesthetic.

---

## Core Modules & Features

1. **100-Point AI ATS Resume Analyzer**: Upload `PDF`, `DOCX`, or `TXT` files (parsed locally on-device) or paste resume text for a 6-category rubric breakdown, missing keyword gap analysis, severity-ranked issues, and one-tap bullet rewrites.
2. **5-Template A4 Resume Builder + AI Import + Tailored Versions**:
   - Real-time proportional A4 preview across 5 recruiter-tested templates (**Modern**, **Classic**, **Minimal**, **Executive**, **Creative**) with unlimited custom hex accent shades.
   - **AI Resume Import**: Upload any existing PDF/DOCX/TXT resume to auto-populate every section via `/ai/parse-resume`.
   - **Tailored Versions Tab**: View, approve (`draft`/`approved`), inspect truthfulness warnings, and export job-tailored resume versions.
   - **Selectable-Text Vector PDF Export**: Generates genuine vector A4 PDFs (never screenshots) ready for ATS parsers.
3. **AI Cover Letter Studio**: Generate, edit, customize accent colors, preview live A4 layouts across 3 templates (**Modern**, **Executive**, **Classic**) and 4 tones, and export selectable-text vector PDFs or plain text.
4. **Live Job Discovery, Explainable AI Match & Resume Tailoring**:
   - Search live listings across global feeds & public company ATS boards (Greenhouse, Lever, Ashby), bookmark/dismiss jobs, or import external job URLs.
   - Run **Explainable AI Match** (0–100% score across 6 weighted criteria with matched/missing skill gaps) and **Tailor Resume for Job** in one tap.
5. **SaaS Account, Quotas, Legal & Role-Gated Admin**:
   - Hardware-encrypted JWT storage (`flutter_secure_storage`), password reset flow, editable Profile & Job Preferences, dynamic 4-quota weekly limits with live reset countdown, JSON data export & permanent account deletion, Plans & Pricing, Privacy Policy & Terms of Service, and an Admin Console visible strictly when `user.role == 'admin'`.

---

## Dependencies & Packages

All Flutter packages are declared in [`pubspec.yaml`](./pubspec.yaml) and documented with their purpose in [`DEPENDENCIES.md`](./DEPENDENCIES.md).

---

## Getting Started

```bash
# 1. Install dependencies
flutter pub get

# 2. Run static analysis & tests
flutter analyze
flutter test

# 3. Run on a connected device or emulator (optional custom API URL)
flutter run --dart-define=API_BASE_URL=https://resumind-iota-eight.vercel.app/api/v1

# 4. Build an installable signed release APK
flutter build apk --release
```
