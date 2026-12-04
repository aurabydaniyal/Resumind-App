import 'dart:typed_data';

import 'package:flutter/material.dart' show Color;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../config/theme.dart';
import '../models/cover_letter_model.dart';

class CoverLetterPdfService {
  static bool _hasUnicodeFonts = false;
  static String get _dot => _hasUnicodeFonts ? '•' : '|';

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
    return cleaned.isEmpty ? 'Resumind_Cover_Letter' : cleaned;
  }

  static Future<void> generateAndSharePdf(CoverLetterModel letter) async {
    final bytes = await buildPdfBytes(letter);
    final fileName = '${_safeFilename(letter.title)}.pdf';
    await Printing.sharePdf(bytes: bytes, filename: fileName);
  }

  static Future<Uint8List> buildPdfBytes(CoverLetterModel letter) async {
    final palette = getThemePalette(letter.accentColor);
    final primary = _toPdfColor(palette.primary);
    final dark = _toPdfColor(palette.dark);
    final lightBg = _toPdfColor(palette.lightBg);
    final borderLight = _toPdfColor(palette.borderLight);

    pw.Font baseFont = pw.Font.helvetica();
    pw.Font boldFont = pw.Font.helveticaBold();
    pw.Font italicFont = pw.Font.helveticaOblique();
    pw.Font serifFont = pw.Font.times();
    pw.Font serifBold = pw.Font.timesBold();
    _hasUnicodeFonts = false;
    try {
      baseFont = await PdfGoogleFonts.interRegular();
      boldFont = await PdfGoogleFonts.interBold();
      italicFont = await PdfGoogleFonts.interItalic();
      serifFont = await PdfGoogleFonts.merriweatherRegular();
      serifBold = await PdfGoogleFonts.merriweatherBold();
      _hasUnicodeFonts = baseFont is pw.TtfFont && serifFont is pw.TtfFont;
    } catch (_) {
      _hasUnicodeFonts = false;
    }

    final isClassic = letter.selectedTemplate == 'classic';
    final isExecutive = letter.selectedTemplate == 'executive';

    final theme = pw.ThemeData.withFont(
      base: isClassic ? serifFont : baseFont,
      bold: isClassic ? serifBold : boldFont,
      italic: italicFont,
    );

    final doc = pw.Document(
      title: _safe(letter.title),
      author: _safe(letter.senderInfo.fullName),
      theme: theme,
    );

    final s = letter.senderInfo;
    final r = letter.recipientInfo;
    final contactParts = [
      if (s.email.trim().isNotEmpty) s.email.trim(),
      if (s.phone.trim().isNotEmpty) s.phone.trim(),
      if (s.location.trim().isNotEmpty) s.location.trim(),
      if (s.linkedin.trim().isNotEmpty) s.linkedin.trim(),
      if (s.website.trim().isNotEmpty) s.website.trim(),
    ];

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: isExecutive
            ? const pw.EdgeInsets.fromLTRB(0, 0, 0, 38)
            : const pw.EdgeInsets.symmetric(horizontal: 44, vertical: 42),
        build: (ctx) {
          final bodyItems = <pw.Widget>[];

          // Header block per template
          if (isExecutive) {
            bodyItems.add(
              pw.Container(
                width: double.infinity,
                padding: const pw.EdgeInsets.fromLTRB(44, 34, 44, 24),
                color: dark,
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      _safe(s.fullName.isEmpty ? 'Candidate Name' : s.fullName),
                      style: pw.TextStyle(
                        color: PdfColors.white,
                        fontSize: 22,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    if (s.title.trim().isNotEmpty ||
                        letter.targetRole.trim().isNotEmpty) ...[
                      pw.SizedBox(height: 4),
                      pw.Text(
                        _safe(
                          s.title.trim().isNotEmpty
                              ? s.title.trim()
                              : letter.targetRole.trim(),
                        ),
                        style: pw.TextStyle(
                          color: PdfColor(0.86, 0.92, 1),
                          fontSize: 11,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                    ],
                    if (contactParts.isNotEmpty) ...[
                      pw.SizedBox(height: 8),
                      pw.Text(
                        _safe(contactParts.join('  $_dot  ')),
                        style: const pw.TextStyle(
                          color: PdfColors.white,
                          fontSize: 9.2,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          } else if (isClassic) {
            bodyItems.add(
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.center,
                children: [
                  pw.Text(
                    _safe(s.fullName.isEmpty ? 'Candidate Name' : s.fullName),
                    style: pw.TextStyle(
                      color: PdfColor.fromHex('#0F172A'),
                      fontSize: 21,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  if (s.title.trim().isNotEmpty ||
                      letter.targetRole.trim().isNotEmpty) ...[
                    pw.SizedBox(height: 3),
                    pw.Text(
                      _safe(
                        s.title.trim().isNotEmpty
                            ? s.title.trim()
                            : letter.targetRole.trim(),
                      ),
                      style: pw.TextStyle(
                        color: primary,
                        fontSize: 10.5,
                        fontStyle: pw.FontStyle.italic,
                      ),
                    ),
                  ],
                  if (contactParts.isNotEmpty) ...[
                    pw.SizedBox(height: 6),
                    pw.Text(
                      _safe(contactParts.join('  $_dot  ')),
                      textAlign: pw.TextAlign.center,
                      style: pw.TextStyle(
                        color: PdfColor.fromHex('#475569'),
                        fontSize: 9,
                      ),
                    ),
                  ],
                  pw.SizedBox(height: 10),
                  pw.Container(height: 1.5, color: primary),
                  pw.SizedBox(height: 16),
                ],
              ),
            );
          } else {
            // Modern template
            bodyItems.add(
              pw.Container(
                padding: const pw.EdgeInsets.only(bottom: 14),
                decoration: pw.BoxDecoration(
                  border: pw.Border(
                    bottom: pw.BorderSide(color: primary, width: 2),
                  ),
                ),
                child: pw.Row(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Expanded(
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text(
                            _safe(
                              s.fullName.isEmpty ? 'Candidate Name' : s.fullName,
                            ),
                            style: pw.TextStyle(
                              color: PdfColor.fromHex('#0F172A'),
                              fontSize: 21,
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                          if (s.title.trim().isNotEmpty ||
                              letter.targetRole.trim().isNotEmpty) ...[
                            pw.SizedBox(height: 3),
                            pw.Text(
                              _safe(
                                s.title.trim().isNotEmpty
                                    ? s.title.trim()
                                    : letter.targetRole.trim(),
                              ),
                              style: pw.TextStyle(
                                color: primary,
                                fontSize: 10.5,
                                fontWeight: pw.FontWeight.bold,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (contactParts.isNotEmpty)
                      pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.end,
                        children: contactParts
                            .take(4)
                            .map(
                              (c) => pw.Padding(
                                padding: const pw.EdgeInsets.only(bottom: 2),
                                child: pw.Text(
                                  _safe(c),
                                  style: pw.TextStyle(
                                    color: PdfColor.fromHex('#475569'),
                                    fontSize: 8.8,
                                  ),
                                ),
                              ),
                            )
                            .toList(),
                      ),
                  ],
                ),
              ),
            );
          }

          final innerContent = <pw.Widget>[
            if (isExecutive) pw.SizedBox(height: 22),
            if (!isExecutive) pw.SizedBox(height: 16),
            // Date & Recipient
            if (letter.date.trim().isNotEmpty)
              pw.Text(
                _safe(letter.date.trim()),
                style: pw.TextStyle(
                  color: PdfColor.fromHex('#475569'),
                  fontSize: 9.8,
                ),
              ),
            if (r.name.trim().isNotEmpty ||
                r.company.trim().isNotEmpty ||
                letter.companyName.trim().isNotEmpty) ...[
              pw.SizedBox(height: 10),
              if (r.name.trim().isNotEmpty)
                pw.Text(
                  _safe(r.name.trim()),
                  style: pw.TextStyle(
                    color: PdfColor.fromHex('#0F172A'),
                    fontSize: 10.2,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              if (r.title.trim().isNotEmpty)
                pw.Text(
                  _safe(r.title.trim()),
                  style: pw.TextStyle(
                    color: PdfColor.fromHex('#475569'),
                    fontSize: 9.6,
                  ),
                ),
              if (r.company.trim().isNotEmpty ||
                  letter.companyName.trim().isNotEmpty)
                pw.Text(
                  _safe(
                    r.company.trim().isNotEmpty
                        ? r.company.trim()
                        : letter.companyName.trim(),
                  ),
                  style: pw.TextStyle(
                    color: PdfColor.fromHex('#334155'),
                    fontSize: 9.8,
                  ),
                ),
              if (r.location.trim().isNotEmpty)
                pw.Text(
                  _safe(r.location.trim()),
                  style: pw.TextStyle(
                    color: PdfColor.fromHex('#64748B'),
                    fontSize: 9.2,
                  ),
                ),
            ],
            if (letter.subjectLine.trim().isNotEmpty) ...[
              pw.SizedBox(height: 14),
              pw.Container(
                padding: const pw.EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: pw.BoxDecoration(
                  color: lightBg,
                  border: pw.Border.all(color: borderLight),
                  borderRadius: pw.BorderRadius.circular(4),
                ),
                child: pw.Text(
                  _safe('Re: ${letter.subjectLine.trim()}'),
                  style: pw.TextStyle(
                    color: dark,
                    fontSize: 10.2,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ),
            ],
            pw.SizedBox(height: 14),
            pw.Text(
              _safe(
                letter.salutation.trim().isEmpty
                    ? 'Dear ${letter.hiringManager},'
                    : letter.salutation.trim(),
              ),
              style: pw.TextStyle(
                color: PdfColor.fromHex('#0F172A'),
                fontSize: 10.5,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            if (letter.openingParagraph.trim().isNotEmpty) ...[
              pw.SizedBox(height: 10),
              pw.Text(
                _safe(letter.openingParagraph.trim()),
                style: pw.TextStyle(
                  color: PdfColor.fromHex('#1E293B'),
                  fontSize: 10,
                  lineSpacing: 3.2,
                ),
              ),
            ],
            for (final p in letter.bodyParagraphs)
              if (p.trim().isNotEmpty) ...[
                pw.SizedBox(height: 10),
                pw.Text(
                  _safe(p.trim()),
                  style: pw.TextStyle(
                    color: PdfColor.fromHex('#1E293B'),
                    fontSize: 10,
                    lineSpacing: 3.2,
                  ),
                ),
              ],
            if (letter.keyHighlights.isNotEmpty) ...[
              pw.SizedBox(height: 12),
              pw.Container(
                padding: const pw.EdgeInsets.all(10),
                decoration: pw.BoxDecoration(
                  color: PdfColor.fromHex('#F8FAFC'),
                  border: pw.Border(
                    left: pw.BorderSide(color: primary, width: 2.5),
                  ),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'KEY IMPACT HIGHLIGHTS',
                      style: pw.TextStyle(
                        color: primary,
                        fontSize: 8.5,
                        fontWeight: pw.FontWeight.bold,
                        letterSpacing: 0.8,
                      ),
                    ),
                    pw.SizedBox(height: 6),
                    for (final h in letter.keyHighlights)
                      if (h.trim().isNotEmpty)
                        pw.Padding(
                          padding: const pw.EdgeInsets.only(bottom: 4),
                          child: pw.Row(
                            crossAxisAlignment: pw.CrossAxisAlignment.start,
                            children: [
                              pw.Text(
                                _hasUnicodeFonts ? '• ' : '* ',
                                style: pw.TextStyle(
                                  color: primary,
                                  fontWeight: pw.FontWeight.bold,
                                  fontSize: 9.5,
                                ),
                              ),
                              pw.Expanded(
                                child: pw.Text(
                                  _safe(h.trim()),
                                  style: pw.TextStyle(
                                    color: PdfColor.fromHex('#1E293B'),
                                    fontSize: 9.5,
                                    lineSpacing: 2.4,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                  ],
                ),
              ),
            ],
            if (letter.closingParagraph.trim().isNotEmpty) ...[
              pw.SizedBox(height: 12),
              pw.Text(
                _safe(letter.closingParagraph.trim()),
                style: pw.TextStyle(
                  color: PdfColor.fromHex('#1E293B'),
                  fontSize: 10,
                  lineSpacing: 3.2,
                ),
              ),
            ],
            pw.SizedBox(height: 18),
            pw.Text(
              _safe(
                letter.signOff.trim().isEmpty
                    ? 'Sincerely,'
                    : letter.signOff.trim(),
              ),
              style: pw.TextStyle(
                color: PdfColor.fromHex('#334155'),
                fontSize: 10,
              ),
            ),
            pw.SizedBox(height: 8),
            pw.Text(
              _safe(s.fullName.isEmpty ? 'Candidate Name' : s.fullName),
              style: pw.TextStyle(
                color: PdfColor.fromHex('#0F172A'),
                fontSize: 10.8,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
          ];

          if (isExecutive) {
            bodyItems.add(
              pw.Padding(
                padding: const pw.EdgeInsets.symmetric(horizontal: 44),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: innerContent,
                ),
              ),
            );
          } else {
            bodyItems.addAll(innerContent);
          }

          return bodyItems;
        },
      ),
    );

    return doc.save();
  }
}
