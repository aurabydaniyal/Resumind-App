import 'dart:typed_data';

import 'package:flutter/material.dart' show Color;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../config/theme.dart';
import '../models/resume_model.dart';
import '../widgets/templates/template_helpers.dart';

class ResumePdfGenerator {
  static bool _hasUnicodeFonts = false;
  static String get _dot => _hasUnicodeFonts ? '•' : '|';
  static String get _emDash => _hasUnicodeFonts ? '—' : '-';

  static String _safe(String text) {
    if (_hasUnicodeFonts) return text;
    return text
        .replaceAll('—', '-')
        .replaceAll('–', '-')
        .replaceAll('•', '*')
        .replaceAll('“', '"')
        .replaceAll('”', '"')
        .replaceAll('’', "'")
        .replaceAll('‘', "'");
  }

  static PdfColor _toPdfColor(Color color) {
    return PdfColor(color.r, color.g, color.b, color.a);
  }

  static String _safeFilename(String title) {
    final cleaned = title
        .trim()
        .replaceAll(RegExp(r'[^a-zA-Z0-9_\-\s]'), '')
        .replaceAll(RegExp(r'\s+'), '_');
    return cleaned.isEmpty ? 'Resumind_Resume' : cleaned;
  }

  static Future<void> generateAndSharePdf(ResumeModel resume) async {
    final bytes = await buildPdfBytes(resume);
    final fileName = '${_safeFilename(resume.title)}.pdf';
    await Printing.sharePdf(bytes: bytes, filename: fileName);
  }

  static Future<Uint8List> buildPdfBytes(ResumeModel resume) async {
    final palette = getThemePalette(resume.accentColor);
    final primary = _toPdfColor(palette.primary);
    final dark = _toPdfColor(palette.dark);
    final darker = _toPdfColor(palette.darker);
    final lightBg = _toPdfColor(palette.lightBg);
    final borderLight = _toPdfColor(palette.borderLight);

    pw.Font baseFont = pw.Font.helvetica();
    pw.Font boldFont = pw.Font.helveticaBold();
    pw.Font semiBoldFont = pw.Font.helveticaBold();
    pw.Font italicFont = pw.Font.helveticaOblique();
    pw.Font serifFont = pw.Font.times();
    pw.Font serifBold = pw.Font.timesBold();
    _hasUnicodeFonts = false;
    try {
      baseFont = await PdfGoogleFonts.interRegular();
      boldFont = await PdfGoogleFonts.interBold();
      semiBoldFont = await PdfGoogleFonts.interSemiBold();
      italicFont = await PdfGoogleFonts.interItalic();
      serifFont = await PdfGoogleFonts.merriweatherRegular();
      serifBold = await PdfGoogleFonts.merriweatherBold();
      _hasUnicodeFonts = baseFont is pw.TtfFont && serifFont is pw.TtfFont;
    } catch (_) {
      // Fallback safely to built-in vector PDF fonts if offline.
      _hasUnicodeFonts = false;
    }

    final isClassic = resume.selectedTemplate == 'classic';
    final theme = pw.ThemeData.withFont(
      base: isClassic ? serifFont : baseFont,
      bold: isClassic ? serifBold : boldFont,
      italic: italicFont,
    );

    final doc = pw.Document(
      title: resume.title,
      author: resume.personalInfo.fullName,
      theme: theme,
    );

    final s = ResumeSections.from(resume);

    switch (resume.selectedTemplate) {
      case 'classic':
        _buildClassicPages(doc, s, primary, darker, borderLight, semiBoldFont);
        break;
      case 'minimal':
        _buildMinimalPages(doc, s, primary, darker, borderLight, semiBoldFont);
        break;
      case 'executive':
        _buildExecutivePages(doc, s, primary, dark, darker, lightBg, borderLight, semiBoldFont);
        break;
      case 'creative':
        _buildCreativePages(doc, s, primary, dark, darker, lightBg, borderLight, semiBoldFont);
        break;
      case 'modern':
      default:
        _buildModernPages(doc, s, primary, dark, darker, lightBg, borderLight, semiBoldFont);
        break;
    }

    return doc.save();
  }

  static String _dateRange(String start, String end, bool current) {
    final s = start.trim();
    final e = current ? 'Present' : end.trim();
    if (s.isEmpty && e.isEmpty) return '';
    if (s.isEmpty) return e;
    if (e.isEmpty) return s;
    return '$s - $e';
  }

  // 1. MODERN: two-column with deep accent sidebar
  static void _buildModernPages(
    pw.Document doc,
    ResumeSections s,
    PdfColor primary,
    PdfColor dark,
    PdfColor darker,
    PdfColor lightBg,
    PdfColor borderLight,
    pw.Font semiBold,
  ) {
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: pw.EdgeInsets.zero,
        build: (_) => pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            pw.Container(
              width: PdfPageFormat.a4.width * 0.32,
              color: darker,
              padding: const pw.EdgeInsets.fromLTRB(18, 28, 16, 24),
              child: _darkSidebar(s, borderLight, darkText: darker, pillSkills: false),
            ),
            pw.Expanded(
              child: pw.Padding(
                padding: const pw.EdgeInsets.fromLTRB(22, 28, 26, 24),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      s.name,
                      style: pw.TextStyle(
                        fontSize: 21,
                        fontWeight: pw.FontWeight.bold,
                        color: darker,
                      ),
                    ),
                    if (s.role.isNotEmpty)
                      pw.Padding(
                        padding: const pw.EdgeInsets.only(top: 3),
                        child: pw.Text(
                          s.role.toUpperCase(),
                          style: pw.TextStyle(
                            fontSize: 9,
                            font: semiBold,
                            letterSpacing: 1.4,
                            color: primary,
                          ),
                        ),
                      ),
                    pw.SizedBox(height: 8),
                    pw.Container(width: 34, height: 2.5, color: primary),
                    if (s.hasSummary) ...[
                      _barTitle('PROFILE', primary, darker, borderLight),
                      pw.Text(
                        s.summary,
                        style: const pw.TextStyle(
                          fontSize: 8.8,
                          color: PdfColors.grey800,
                          lineSpacing: 2,
                        ),
                      ),
                    ],
                    if (s.experience.isNotEmpty) ...[
                      _barTitle('EXPERIENCE', primary, darker, borderLight),
                      ...s.experience
                          .map((exp) => _experienceBlock(exp, primary, darker, semiBold)),
                    ],
                    if (s.projects.isNotEmpty) ...[
                      _barTitle('PROJECTS', primary, darker, borderLight),
                      ...s.projects.map((p) => _projectBlock(p, primary, darker, lightBg)),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // 2. CLASSIC: centered serif masthead with double rule
  static void _buildClassicPages(
    pw.Document doc,
    ResumeSections s,
    PdfColor primary,
    PdfColor darker,
    PdfColor borderLight,
    pw.Font semiBold,
  ) {
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(38),
        build: (_) => [
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.center,
            children: [
              pw.Text(
                s.name.toUpperCase(),
                textAlign: pw.TextAlign.center,
                style: pw.TextStyle(
                  fontSize: 20,
                  fontWeight: pw.FontWeight.bold,
                  letterSpacing: 2,
                  color: darker,
                ),
              ),
              if (s.role.isNotEmpty)
                pw.Padding(
                  padding: const pw.EdgeInsets.only(top: 4),
                  child: pw.Text(
                    s.role,
                    style: pw.TextStyle(
                      fontSize: 10.5,
                      fontStyle: pw.FontStyle.italic,
                      color: primary,
                    ),
                  ),
                ),
              if (s.contacts.isNotEmpty)
                pw.Padding(
                  padding: const pw.EdgeInsets.only(top: 6),
                  child: pw.Text(
                    s.contacts.join('  |  '),
                    textAlign: pw.TextAlign.center,
                    style: const pw.TextStyle(fontSize: 8.5, color: PdfColors.grey700),
                  ),
                ),
            ],
          ),
          pw.SizedBox(height: 10),
          pw.Container(height: 1.8, color: darker),
          pw.SizedBox(height: 2),
          pw.Container(height: 0.7, color: primary),
          pw.SizedBox(height: 6),
          ..._singleColumnSections(s, primary, darker, PdfColors.grey100, borderLight, semiBold),
        ],
      ),
    );
  }

  // 3. MINIMAL: left label gutter + wide content column
  static void _buildMinimalPages(
    pw.Document doc,
    ResumeSections s,
    PdfColor primary,
    PdfColor darker,
    PdfColor borderLight,
    pw.Font semiBold,
  ) {
    pw.Widget row(String label, pw.Widget child) {
      return pw.Padding(
        padding: const pw.EdgeInsets.only(top: 12),
        child: pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.SizedBox(
              width: 90,
              child: pw.Text(
                label.toUpperCase(),
                style: pw.TextStyle(
                  fontSize: 7.8,
                  fontWeight: pw.FontWeight.bold,
                  letterSpacing: 1.4,
                  color: primary,
                ),
              ),
            ),
            pw.Expanded(child: child),
          ],
        ),
      );
    }

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(38),
        build: (_) => [
          pw.Container(width: 26, height: 3, color: primary),
          pw.SizedBox(height: 10),
          pw.Text(
            s.name,
            style: pw.TextStyle(
              fontSize: 24,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.grey900,
            ),
          ),
          if (s.role.isNotEmpty)
            pw.Padding(
              padding: const pw.EdgeInsets.only(top: 3),
              child: pw.Text(
                s.role,
                style: pw.TextStyle(fontSize: 11, font: semiBold, color: primary),
              ),
            ),
          if (s.contacts.isNotEmpty)
            pw.Padding(
              padding: const pw.EdgeInsets.only(top: 6),
              child: pw.Text(
                s.contacts.map(_safe).join('   $_dot   '),
                style: const pw.TextStyle(fontSize: 8.5, color: PdfColors.grey600),
              ),
            ),
          pw.SizedBox(height: 10),
          pw.Divider(color: PdfColors.grey300, thickness: 0.7),
          if (s.hasSummary)
            row(
              'Profile',
              pw.Text(
                s.summary,
                style: const pw.TextStyle(
                  fontSize: 8.8,
                  color: PdfColors.grey800,
                  lineSpacing: 2,
                ),
              ),
            ),
          if (s.experience.isNotEmpty)
            row(
              'Experience',
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: s.experience
                    .map((exp) => _experienceBlock(exp, primary, darker, semiBold))
                    .toList(),
              ),
            ),
          if (s.projects.isNotEmpty)
            row(
              'Projects',
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: s.projects
                    .map((p) => _projectBlock(p, primary, darker, PdfColors.white))
                    .toList(),
              ),
            ),
          if (s.skills.isNotEmpty)
            row(
              'Skills',
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: s.skills
                    .map(
                      (sg) => pw.Padding(
                        padding: const pw.EdgeInsets.only(bottom: 4),
                        child: pw.RichText(
                          text: pw.TextSpan(
                            children: [
                              pw.TextSpan(
                                text: '${sg.category}: ',
                                style: pw.TextStyle(
                                  fontSize: 8.8,
                                  fontWeight: pw.FontWeight.bold,
                                  color: darker,
                                ),
                              ),
                              pw.TextSpan(
                                text: sg.items.join('  /  '),
                                style: const pw.TextStyle(
                                  fontSize: 8.8,
                                  color: PdfColors.grey800,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
          if (s.education.isNotEmpty)
            row(
              'Education',
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: s.education.map((e) => _eduRow(e, darker)).toList(),
              ),
            ),
          if (s.certs.isNotEmpty)
            row(
              'Certifications',
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: s.certs.map((c) => _certRow(c, darker)).toList(),
              ),
            ),
        ],
      ),
    );
  }

  // 4. EXECUTIVE: full-width header band + 2-column body
  static void _buildExecutivePages(
    pw.Document doc,
    ResumeSections s,
    PdfColor primary,
    PdfColor dark,
    PdfColor darker,
    PdfColor lightBg,
    PdfColor borderLight,
    pw.Font semiBold,
  ) {
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: pw.EdgeInsets.zero,
        build: (_) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            pw.Container(
              padding: const pw.EdgeInsets.fromLTRB(32, 26, 32, 18),
              decoration: pw.BoxDecoration(
                color: darker,
                border: pw.Border(bottom: pw.BorderSide(color: primary, width: 3.5)),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    s.name.toUpperCase(),
                    style: pw.TextStyle(
                      fontSize: 21,
                      fontWeight: pw.FontWeight.bold,
                      letterSpacing: 1.5,
                      color: PdfColors.white,
                    ),
                  ),
                  if (s.role.isNotEmpty)
                    pw.Padding(
                      padding: const pw.EdgeInsets.only(top: 4),
                      child: pw.Text(
                        s.role,
                        style: pw.TextStyle(
                          fontSize: 10.5,
                          font: semiBold,
                          color: borderLight,
                        ),
                      ),
                    ),
                  if (s.contacts.isNotEmpty)
                    pw.Padding(
                      padding: const pw.EdgeInsets.only(top: 8),
                      child: pw.Text(
                        s.contacts.map(_safe).join('  $_dot  '),
                        style: const pw.TextStyle(
                          fontSize: 8.2,
                          color: PdfColors.grey200,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            pw.Expanded(
              child: pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                children: [
                  pw.Expanded(
                    flex: 63,
                    child: pw.Padding(
                      padding: const pw.EdgeInsets.fromLTRB(28, 12, 20, 22),
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          if (s.hasSummary) ...[
                            _barTitle('EXECUTIVE SUMMARY', primary, darker, borderLight),
                            pw.Text(
                              s.summary,
                              style: const pw.TextStyle(
                                fontSize: 8.8,
                                color: PdfColors.grey800,
                                lineSpacing: 2,
                              ),
                            ),
                          ],
                          if (s.experience.isNotEmpty) ...[
                            _barTitle('PROFESSIONAL EXPERIENCE', primary, darker, borderLight),
                            ...s.experience.map(
                              (exp) => _experienceBlock(exp, primary, darker, semiBold),
                            ),
                          ],
                          if (s.projects.isNotEmpty) ...[
                            _barTitle('KEY INITIATIVES', primary, darker, borderLight),
                            ...s.projects
                                .map((p) => _projectBlock(p, primary, darker, lightBg)),
                          ],
                        ],
                      ),
                    ),
                  ),
                  pw.Expanded(
                    flex: 37,
                    child: pw.Container(
                      color: lightBg,
                      padding: const pw.EdgeInsets.fromLTRB(18, 12, 22, 22),
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          if (s.skills.isNotEmpty) ...[
                            _barTitle('EXPERTISE', primary, darker, borderLight),
                            ...s.skills.map(
                              (sg) => pw.Padding(
                                padding: const pw.EdgeInsets.only(bottom: 7),
                                child: pw.Column(
                                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                                  children: [
                                    pw.Text(
                                      sg.category,
                                      style: pw.TextStyle(
                                        fontSize: 8.5,
                                        fontWeight: pw.FontWeight.bold,
                                        color: dark,
                                      ),
                                    ),
                                    pw.SizedBox(height: 2),
                                    pw.Text(
                                      sg.items.map(_safe).join(' $_dot '),
                                      style: const pw.TextStyle(
                                        fontSize: 8,
                                        color: PdfColors.grey800,
                                        lineSpacing: 1.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                          if (s.education.isNotEmpty) ...[
                            _barTitle('EDUCATION', primary, darker, borderLight),
                            ...s.education.map((e) => _eduRow(e, darker)),
                          ],
                          if (s.certs.isNotEmpty) ...[
                            _barTitle('CERTIFICATIONS', primary, darker, borderLight),
                            ...s.certs.map((c) => _certRow(c, darker)),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // 5. CREATIVE: vivid primary sidebar with monogram + main column
  static void _buildCreativePages(
    pw.Document doc,
    ResumeSections s,
    PdfColor primary,
    PdfColor dark,
    PdfColor darker,
    PdfColor lightBg,
    PdfColor borderLight,
    pw.Font semiBold,
  ) {
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: pw.EdgeInsets.zero,
        build: (_) => pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            pw.Container(
              width: PdfPageFormat.a4.width * 0.31,
              color: primary,
              padding: const pw.EdgeInsets.fromLTRB(18, 28, 16, 24),
              child: _darkSidebar(s, borderLight, darkText: darker, pillSkills: true),
            ),
            pw.Expanded(
              child: pw.Padding(
                padding: const pw.EdgeInsets.fromLTRB(22, 28, 26, 24),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      s.name,
                      style: pw.TextStyle(
                        fontSize: 22,
                        fontWeight: pw.FontWeight.bold,
                        color: darker,
                      ),
                    ),
                    if (s.role.isNotEmpty)
                      pw.Padding(
                        padding: const pw.EdgeInsets.only(top: 5),
                        child: pw.Container(
                          padding: const pw.EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: pw.BoxDecoration(
                            color: primary,
                            borderRadius: pw.BorderRadius.circular(10),
                          ),
                          child: pw.Text(
                            s.role,
                            style: pw.TextStyle(
                              fontSize: 8.8,
                              font: semiBold,
                              color: PdfColors.white,
                            ),
                          ),
                        ),
                      ),
                    if (s.hasSummary) ...[
                      pw.SizedBox(height: 10),
                      pw.Container(
                        width: double.infinity,
                        padding: const pw.EdgeInsets.all(9),
                        decoration: pw.BoxDecoration(
                          color: lightBg,
                          border: pw.Border(
                            left: pw.BorderSide(color: primary, width: 3),
                          ),
                        ),
                        child: pw.Text(
                          s.summary,
                          style: pw.TextStyle(
                            fontSize: 8.6,
                            fontStyle: pw.FontStyle.italic,
                            color: PdfColors.grey800,
                            lineSpacing: 1.9,
                          ),
                        ),
                      ),
                    ],
                    if (s.experience.isNotEmpty) ...[
                      _barTitle('EXPERIENCE', primary, darker, borderLight),
                      ...s.experience
                          .map((exp) => _experienceBlock(exp, primary, darker, semiBold)),
                    ],
                    if (s.projects.isNotEmpty) ...[
                      _barTitle('PROJECTS', primary, darker, borderLight),
                      ...s.projects.map((p) => _projectBlock(p, primary, darker, lightBg)),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static pw.Widget _darkSidebar(
    ResumeSections s,
    PdfColor accentSoft, {
    required PdfColor darkText,
    required bool pillSkills,
  }) {
    pw.Widget head(String title) {
      return pw.Padding(
        padding: const pw.EdgeInsets.only(top: 14, bottom: 6),
        child: pw.Text(
          title,
          style: pw.TextStyle(
            fontSize: 8,
            fontWeight: pw.FontWeight.bold,
            letterSpacing: 1.4,
            color: PdfColors.white,
          ),
        ),
      );
    }

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Container(
          width: 44,
          height: 44,
          alignment: pw.Alignment.center,
          decoration: pw.BoxDecoration(
            shape: pillSkills ? pw.BoxShape.circle : pw.BoxShape.rectangle,
            borderRadius: pillSkills ? null : pw.BorderRadius.circular(10),
            border: pw.Border.all(color: PdfColors.white, width: 1.5),
          ),
          child: pw.Text(
            initialsOf(s.name),
            style: pw.TextStyle(
              fontSize: 15,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.white,
            ),
          ),
        ),
        if (s.contacts.isNotEmpty) ...[
          head('CONTACT'),
          ...s.contacts.map(
            (c) => pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 3.5),
              child: pw.Text(
                c,
                style: const pw.TextStyle(fontSize: 7.8, color: PdfColors.grey200),
              ),
            ),
          ),
        ],
        if (s.skills.isNotEmpty) ...[
          head('SKILLS'),
          ...s.skills.map(
            (sg) => pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 7),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    sg.category,
                    style: pw.TextStyle(
                      fontSize: 7.8,
                      fontWeight: pw.FontWeight.bold,
                      color: accentSoft,
                    ),
                  ),
                  pw.SizedBox(height: 3),
                  if (pillSkills)
                    pw.Wrap(
                      spacing: 3,
                      runSpacing: 3,
                      children: sg.items
                          .map(
                            (item) => pw.Container(
                              padding: const pw.EdgeInsets.symmetric(
                                horizontal: 5,
                                vertical: 1.8,
                              ),
                              decoration: pw.BoxDecoration(
                                color: PdfColors.white,
                                borderRadius: pw.BorderRadius.circular(8),
                              ),
                              child: pw.Text(
                                item,
                                style: pw.TextStyle(
                                  fontSize: 7.2,
                                  fontWeight: pw.FontWeight.bold,
                                  color: darkText,
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    )
                  else
                    pw.Text(
                      sg.items.map(_safe).join(' $_dot '),
                      style: const pw.TextStyle(
                        fontSize: 7.8,
                        color: PdfColors.white,
                        lineSpacing: 1.5,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
        if (s.education.isNotEmpty) ...[
          head('EDUCATION'),
          ...s.education.map(
            (e) => pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 7),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    e.institution,
                    style: pw.TextStyle(
                      fontSize: 8.2,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.white,
                    ),
                  ),
                  pw.Text(
                    _safe(educationLine(e)),
                    style: const pw.TextStyle(fontSize: 7.6, color: PdfColors.grey200),
                  ),
                  if (_dateRange(e.startDate, e.endDate, false).isNotEmpty)
                    pw.Text(
                      _dateRange(e.startDate, e.endDate, false),
                      style: pw.TextStyle(fontSize: 7.2, color: accentSoft),
                    ),
                ],
              ),
            ),
          ),
        ],
        if (s.certs.isNotEmpty) ...[
          head('CERTIFICATIONS'),
          ...s.certs.map(
            (c) => pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 5),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    _safe(c.name),
                    style: pw.TextStyle(
                      fontSize: 8,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.white,
                    ),
                  ),
                  if (c.issuer.trim().isNotEmpty || c.date.trim().isNotEmpty)
                    pw.Text(
                      [c.issuer, c.date]
                          .where((x) => x.trim().isNotEmpty)
                          .map(_safe)
                          .join(' $_dot '),
                      style: const pw.TextStyle(fontSize: 7.3, color: PdfColors.grey200),
                    ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  static pw.Widget _barTitle(
    String title,
    PdfColor primary,
    PdfColor darker,
    PdfColor borderLight,
  ) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(top: 12, bottom: 6),
      child: pw.Row(
        children: [
          pw.Container(width: 3, height: 10, color: primary),
          pw.SizedBox(width: 6),
          pw.Text(
            title,
            style: pw.TextStyle(
              fontSize: 8.8,
              fontWeight: pw.FontWeight.bold,
              letterSpacing: 1.2,
              color: darker,
            ),
          ),
          pw.SizedBox(width: 6),
          pw.Expanded(child: pw.Container(height: 0.7, color: borderLight)),
        ],
      ),
    );
  }

  static List<pw.Widget> _singleColumnSections(
    ResumeSections s,
    PdfColor primary,
    PdfColor darker,
    PdfColor lightBg,
    PdfColor borderLight,
    pw.Font semiBold,
  ) {
    final widgets = <pw.Widget>[];

    pw.Widget header(String label) {
      return pw.Container(
        width: double.infinity,
        margin: const pw.EdgeInsets.only(top: 10, bottom: 6),
        padding: const pw.EdgeInsets.only(bottom: 3),
        decoration: pw.BoxDecoration(
          border: pw.Border(bottom: pw.BorderSide(color: darker, width: 0.8)),
        ),
        child: pw.Text(
          label.toUpperCase(),
          style: pw.TextStyle(
            fontSize: 9.2,
            fontWeight: pw.FontWeight.bold,
            letterSpacing: 1.4,
            color: primary,
          ),
        ),
      );
    }

    if (s.hasSummary) {
      widgets.add(header('Professional Summary'));
      widgets.add(
        pw.Text(
          s.summary,
          style: const pw.TextStyle(
            fontSize: 9,
            color: PdfColors.grey800,
            lineSpacing: 2.2,
          ),
        ),
      );
    }

    if (s.experience.isNotEmpty) {
      widgets.add(header('Professional Experience'));
      for (final exp in s.experience) {
        widgets.add(_experienceBlock(exp, primary, darker, semiBold));
      }
    }

    if (s.projects.isNotEmpty) {
      widgets.add(header('Selected Projects'));
      for (final proj in s.projects) {
        widgets.add(_projectBlock(proj, primary, darker, lightBg));
      }
    }

    if (s.education.isNotEmpty) {
      widgets.add(header('Education'));
      for (final edu in s.education) {
        widgets.add(_eduRow(edu, darker));
      }
    }

    if (s.skills.isNotEmpty) {
      widgets.add(header('Core Competencies'));
      for (final sg in s.skills) {
        widgets.add(
          pw.Padding(
            padding: const pw.EdgeInsets.only(bottom: 4),
            child: pw.RichText(
              text: pw.TextSpan(
                children: [
                  pw.TextSpan(
                    text: '${sg.category}: ',
                    style: pw.TextStyle(
                      fontSize: 8.8,
                      fontWeight: pw.FontWeight.bold,
                      color: darker,
                    ),
                  ),
                  pw.TextSpan(
                    text: sg.items.join(', '),
                    style: const pw.TextStyle(fontSize: 8.8, color: PdfColors.grey800),
                  ),
                ],
              ),
            ),
          ),
        );
      }
    }

    if (s.certs.isNotEmpty) {
      widgets.add(header('Certifications'));
      for (final cert in s.certs) {
        widgets.add(_certRow(cert, darker));
      }
    }

    return widgets;
  }

  static pw.Widget _eduRow(EducationItem edu, PdfColor darker) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 6),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  edu.institution,
                  style: pw.TextStyle(
                    fontSize: 9,
                    fontWeight: pw.FontWeight.bold,
                    color: darker,
                  ),
                ),
                pw.Text(
                  _safe(educationLine(edu)),
                  style: const pw.TextStyle(fontSize: 8.4, color: PdfColors.grey700),
                ),
              ],
            ),
          ),
          pw.Text(
            _dateRange(edu.startDate, edu.endDate, false),
            style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600),
          ),
        ],
      ),
    );
  }

  static pw.Widget _certRow(CertificationItem cert, PdfColor darker) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 4),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Expanded(
            child: pw.RichText(
              text: pw.TextSpan(
                children: [
                  pw.TextSpan(
                    text: _safe(cert.name),
                    style: pw.TextStyle(
                      fontSize: 8.8,
                      fontWeight: pw.FontWeight.bold,
                      color: darker,
                    ),
                  ),
                  if (cert.issuer.trim().isNotEmpty)
                    pw.TextSpan(
                      text: ' $_emDash ${_safe(cert.issuer)}',
                      style: const pw.TextStyle(fontSize: 8.5, color: PdfColors.grey700),
                    ),
                ],
              ),
            ),
          ),
          if (cert.date.trim().isNotEmpty)
            pw.Text(
              cert.date,
              style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600),
            ),
        ],
      ),
    );
  }

  static pw.Widget _experienceBlock(
    ExperienceItem exp,
    PdfColor primary,
    PdfColor darker,
    pw.Font semiBold,
  ) {
    final range = _dateRange(exp.startDate, exp.endDate, exp.current);
    final bullets = exp.bullets.where((b) => b.trim().isNotEmpty).toList();
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 8),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Expanded(
                child: pw.Text(
                  exp.role.isEmpty ? exp.company : exp.role,
                  style: pw.TextStyle(
                    fontSize: 9.6,
                    fontWeight: pw.FontWeight.bold,
                    color: darker,
                  ),
                ),
              ),
              if (range.isNotEmpty)
                pw.Text(
                  range,
                  style: pw.TextStyle(
                    fontSize: 8.2,
                    font: semiBold,
                    color: PdfColors.grey600,
                  ),
                ),
            ],
          ),
          if (exp.company.trim().isNotEmpty || exp.location.trim().isNotEmpty)
            pw.Text(
              [exp.company, exp.location].where((s) => s.trim().isNotEmpty).map(_safe).join('  $_dot  '),
              style: pw.TextStyle(fontSize: 8.5, color: primary, font: semiBold),
            ),
          if (bullets.isNotEmpty) pw.SizedBox(height: 3),
          ...bullets.map(
            (b) => pw.Padding(
              padding: const pw.EdgeInsets.only(left: 4, bottom: 2),
              child: pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Padding(
                    padding: const pw.EdgeInsets.only(top: 3.4, right: 6),
                    child: pw.Container(
                      width: 3.2,
                      height: 3.2,
                      decoration: pw.BoxDecoration(
                        color: primary,
                        shape: pw.BoxShape.circle,
                      ),
                    ),
                  ),
                  pw.Expanded(
                    child: pw.Text(
                      _safe(b),
                      style: const pw.TextStyle(
                        fontSize: 8.5,
                        color: PdfColors.grey800,
                        lineSpacing: 1.7,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _projectBlock(
    ProjectItem p,
    PdfColor primary,
    PdfColor darker,
    PdfColor lightBg,
  ) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 6),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Expanded(
                child: pw.Text(
                  p.name,
                  style: pw.TextStyle(
                    fontSize: 9.2,
                    fontWeight: pw.FontWeight.bold,
                    color: darker,
                  ),
                ),
              ),
              if (p.link.trim().isNotEmpty)
                pw.Text(
                  p.link,
                  style: pw.TextStyle(fontSize: 7.8, color: primary),
                ),
            ],
          ),
          if (p.technologies.isNotEmpty)
            pw.Padding(
              padding: const pw.EdgeInsets.only(top: 1, bottom: 2),
              child: pw.Text(
                p.technologies.map(_safe).join(' $_dot '),
                style: pw.TextStyle(fontSize: 7.8, color: primary),
              ),
            ),
          if (p.description.trim().isNotEmpty)
            pw.Text(
              p.description,
              style: const pw.TextStyle(
                fontSize: 8.5,
                color: PdfColors.grey800,
                lineSpacing: 1.7,
              ),
            ),
        ],
      ),
    );
  }
}
