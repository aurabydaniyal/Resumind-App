import 'package:flutter/material.dart';

import '../config/theme.dart';
import '../models/cover_letter_model.dart';

/// Proportional crisp white A4 cover-letter viewport rendering the 3 templates:
/// `modern`, `executive`, and `classic` with dynamic hex accentColor.
class CoverLetterA4Preview extends StatelessWidget {
  final CoverLetterModel letter;

  const CoverLetterA4Preview({super.key, required this.letter});

  @override
  Widget build(BuildContext context) {
    final palette = getThemePalette(letter.accentColor);
    final isClassic = letter.selectedTemplate == 'classic';
    final isExecutive = letter.selectedTemplate == 'executive';
    final s = letter.senderInfo;
    final r = letter.recipientInfo;

    final contactParts = [
      if (s.email.trim().isNotEmpty) s.email.trim(),
      if (s.phone.trim().isNotEmpty) s.phone.trim(),
      if (s.location.trim().isNotEmpty) s.location.trim(),
      if (s.linkedin.trim().isNotEmpty) s.linkedin.trim(),
      if (s.website.trim().isNotEmpty) s.website.trim(),
    ];

    final fontFamily = isClassic ? 'serif' : null;
    final bodyStyle = TextStyle(
      color: const Color(0xFF1E293B),
      fontSize: 10.2,
      height: 1.5,
      fontFamily: fontFamily,
    );

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
        boxShadow: [
          BoxShadow(
            color: palette.primary.withValues(alpha: 0.22),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.topCenter,
        child: SizedBox(
          width: 595,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 740),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (isExecutive)
                  Container(
                    width: double.infinity,
                    color: palette.dark,
                    padding: const EdgeInsets.fromLTRB(44, 34, 44, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.fullName.trim().isEmpty
                              ? 'Candidate Name'
                              : s.fullName.trim(),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        if (s.title.trim().isNotEmpty ||
                            letter.targetRole.trim().isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            s.title.trim().isNotEmpty
                                ? s.title.trim()
                                : letter.targetRole.trim(),
                            style: const TextStyle(
                              color: Color(0xFFDBEAFE),
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                        if (contactParts.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text(
                            contactParts.join('  •  '),
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.88),
                              fontSize: 9.5,
                            ),
                          ),
                        ],
                      ],
                    ),
                  )
                else if (isClassic)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(44, 38, 44, 0),
                    child: Column(
                      children: [
                        Center(
                          child: Text(
                            s.fullName.trim().isEmpty
                                ? 'Candidate Name'
                                : s.fullName.trim(),
                            style: TextStyle(
                              color: const Color(0xFF0F172A),
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                              fontFamily: fontFamily,
                            ),
                          ),
                        ),
                        if (s.title.trim().isNotEmpty ||
                            letter.targetRole.trim().isNotEmpty) ...[
                          const SizedBox(height: 3),
                          Center(
                            child: Text(
                              s.title.trim().isNotEmpty
                                  ? s.title.trim()
                                  : letter.targetRole.trim(),
                              style: TextStyle(
                                color: palette.primary,
                                fontSize: 11,
                                fontStyle: FontStyle.italic,
                                fontFamily: fontFamily,
                              ),
                            ),
                          ),
                        ],
                        if (contactParts.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Center(
                            child: Text(
                              contactParts.join('  •  '),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: const Color(0xFF475569),
                                fontSize: 9.2,
                                fontFamily: fontFamily,
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 12),
                        Container(height: 1.5, color: palette.primary),
                      ],
                    ),
                  )
                else
                  Padding(
                    padding: const EdgeInsets.fromLTRB(44, 38, 44, 0),
                    child: Container(
                      padding: const EdgeInsets.only(bottom: 14),
                      decoration: BoxDecoration(
                        border: Border(
                          bottom: BorderSide(color: palette.primary, width: 2),
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  s.fullName.trim().isEmpty
                                      ? 'Candidate Name'
                                      : s.fullName.trim(),
                                  style: const TextStyle(
                                    color: Color(0xFF0F172A),
                                    fontSize: 22,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                if (s.title.trim().isNotEmpty ||
                                    letter.targetRole.trim().isNotEmpty) ...[
                                  const SizedBox(height: 3),
                                  Text(
                                    s.title.trim().isNotEmpty
                                        ? s.title.trim()
                                        : letter.targetRole.trim(),
                                    style: TextStyle(
                                      color: palette.primary,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          if (contactParts.isNotEmpty)
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: contactParts
                                  .take(4)
                                  .map(
                                    (c) => Padding(
                                      padding: const EdgeInsets.only(bottom: 2),
                                      child: Text(
                                        c,
                                        style: const TextStyle(
                                          color: Color(0xFF475569),
                                          fontSize: 9,
                                        ),
                                      ),
                                    ),
                                  )
                                  .toList(),
                            ),
                        ],
                      ),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(44, 20, 44, 40),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (letter.date.trim().isNotEmpty)
                        Text(
                          letter.date.trim(),
                          style: TextStyle(
                            color: const Color(0xFF475569),
                            fontSize: 10,
                            fontFamily: fontFamily,
                          ),
                        ),
                      if (r.name.trim().isNotEmpty ||
                          r.company.trim().isNotEmpty ||
                          letter.companyName.trim().isNotEmpty) ...[
                        const SizedBox(height: 10),
                        if (r.name.trim().isNotEmpty)
                          Text(
                            r.name.trim(),
                            style: TextStyle(
                              color: const Color(0xFF0F172A),
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              fontFamily: fontFamily,
                            ),
                          ),
                        if (r.title.trim().isNotEmpty)
                          Text(
                            r.title.trim(),
                            style: TextStyle(
                              color: const Color(0xFF475569),
                              fontSize: 9.8,
                              fontFamily: fontFamily,
                            ),
                          ),
                        if (r.company.trim().isNotEmpty ||
                            letter.companyName.trim().isNotEmpty)
                          Text(
                            r.company.trim().isNotEmpty
                                ? r.company.trim()
                                : letter.companyName.trim(),
                            style: TextStyle(
                              color: const Color(0xFF334155),
                              fontSize: 10,
                              fontFamily: fontFamily,
                            ),
                          ),
                      ],
                      if (letter.subjectLine.trim().isNotEmpty) ...[
                        const SizedBox(height: 14),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: palette.lightBg,
                            borderRadius: BorderRadius.circular(5),
                            border: Border.all(color: palette.borderLight),
                          ),
                          child: Text(
                            'Re: ${letter.subjectLine.trim()}',
                            style: TextStyle(
                              color: palette.dark,
                              fontSize: 10.2,
                              fontWeight: FontWeight.w700,
                              fontFamily: fontFamily,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),
                      Text(
                        letter.salutation.trim().isEmpty
                            ? 'Dear ${letter.hiringManager},'
                            : letter.salutation.trim(),
                        style: TextStyle(
                          color: const Color(0xFF0F172A),
                          fontSize: 10.6,
                          fontWeight: FontWeight.w700,
                          fontFamily: fontFamily,
                        ),
                      ),
                      if (letter.openingParagraph.trim().isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Text(letter.openingParagraph.trim(), style: bodyStyle),
                      ],
                      for (final p in letter.bodyParagraphs)
                        if (p.trim().isNotEmpty) ...[
                          const SizedBox(height: 10),
                          Text(p.trim(), style: bodyStyle),
                        ],
                      if (letter.keyHighlights.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(11),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8FAFC),
                            border: Border(
                              left: BorderSide(
                                color: palette.primary,
                                width: 2.5,
                              ),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'KEY IMPACT HIGHLIGHTS',
                                style: TextStyle(
                                  color: palette.primary,
                                  fontSize: 8.8,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.8,
                                ),
                              ),
                              const SizedBox(height: 6),
                              for (final h in letter.keyHighlights)
                                if (h.trim().isNotEmpty)
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 4),
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '• ',
                                          style: TextStyle(
                                            color: palette.primary,
                                            fontWeight: FontWeight.w800,
                                            fontSize: 10,
                                          ),
                                        ),
                                        Expanded(
                                          child: Text(
                                            h.trim(),
                                            style: bodyStyle.copyWith(
                                              fontSize: 9.8,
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
                        const SizedBox(height: 12),
                        Text(letter.closingParagraph.trim(), style: bodyStyle),
                      ],
                      const SizedBox(height: 20),
                      Text(
                        letter.signOff.trim().isEmpty
                            ? 'Sincerely,'
                            : letter.signOff.trim(),
                        style: bodyStyle,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        s.fullName.trim().isEmpty
                            ? 'Candidate Name'
                            : s.fullName.trim(),
                        style: TextStyle(
                          color: const Color(0xFF0F172A),
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          fontFamily: fontFamily,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
