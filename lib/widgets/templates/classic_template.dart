import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../config/theme.dart';
import '../../models/resume_model.dart';
import 'template_helpers.dart';

/// Classic: centered serif masthead with a double rule and traditional
/// single-column section flow.
class ClassicResumeTemplate extends StatelessWidget {
  final ResumeModel data;
  final ResumeThemePalette palette;

  const ClassicResumeTemplate({
    super.key,
    required this.data,
    required this.palette,
  });

  static const _ink = Color(0xFF1E293B);
  static const _body = Color(0xFF334155);
  static const _muted = Color(0xFF64748B);

  @override
  Widget build(BuildContext context) {
    final s = ResumeSections.from(data);
    final serif = GoogleFonts.merriweather();

    Widget heading(String title) {
      return Padding(
        padding: const EdgeInsets.only(top: 22, bottom: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: serif.copyWith(
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
                letterSpacing: 2.2,
                color: palette.primary,
              ),
            ),
            const SizedBox(height: 5),
            Container(height: 1, color: palette.darker.withValues(alpha: 0.55)),
          ],
        ),
      );
    }

    Widget twoEnds(Widget left, String right) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: left),
          if (right.isNotEmpty) ...[
            const SizedBox(width: 12),
            Text(
              right,
              style: serif.copyWith(
                fontSize: 11,
                fontStyle: FontStyle.italic,
                color: _muted,
              ),
            ),
          ],
        ],
      );
    }

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: kA4Height),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 56, vertical: 50),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Masthead
            Center(
              child: Column(
                children: [
                  Text(
                    s.name.toUpperCase(),
                    textAlign: TextAlign.center,
                    style: serif.copyWith(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 3.2,
                      color: palette.darker,
                      height: 1.2,
                    ),
                  ),
                  if (s.role.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      s.role,
                      textAlign: TextAlign.center,
                      style: serif.copyWith(
                        fontSize: 13.5,
                        fontStyle: FontStyle.italic,
                        color: palette.primary,
                      ),
                    ),
                  ],
                  if (s.contacts.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(
                      s.contacts.join('   |   '),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 11,
                        color: _muted,
                        height: 1.5,
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  Container(height: 2.5, color: palette.darker),
                  const SizedBox(height: 3),
                  Container(height: 0.8, color: palette.primary),
                ],
              ),
            ),

            if (s.hasSummary) ...[
              heading('PROFESSIONAL SUMMARY'),
              Text(
                s.summary,
                style: serif.copyWith(fontSize: 11.8, color: _body, height: 1.75),
              ),
            ],

            if (s.experience.isNotEmpty) ...[
              heading('PROFESSIONAL EXPERIENCE'),
              ...s.experience.map((exp) {
                final range = formatDateRange(exp.startDate, exp.endDate, exp.current);
                final bullets = cleanBullets(exp.bullets);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 15),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      twoEnds(
                        Text(
                          exp.company.isEmpty ? exp.role : exp.company,
                          style: serif.copyWith(
                            fontSize: 12.8,
                            fontWeight: FontWeight.w800,
                            color: _ink,
                          ),
                        ),
                        range,
                      ),
                      if (exp.company.isNotEmpty && exp.role.isNotEmpty ||
                          exp.location.trim().isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 2, bottom: 6),
                          child: Text(
                            [
                              if (exp.company.isNotEmpty) exp.role,
                              exp.location,
                            ].where((e) => e.trim().isNotEmpty).join('  —  '),
                            style: serif.copyWith(
                              fontSize: 11.8,
                              fontStyle: FontStyle.italic,
                              color: palette.primary,
                            ),
                          ),
                        ),
                      ...bullets.map(
                        (b) => buildBulletRow(
                          b,
                          palette.darker,
                          indent: 4,
                          textStyle: serif.copyWith(
                            fontSize: 11.2,
                            color: _body,
                            height: 1.65,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],

            if (s.projects.isNotEmpty) ...[
              heading('SELECTED PROJECTS'),
              ...s.projects.map(
                (p) => Padding(
                  padding: const EdgeInsets.only(bottom: 11),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      twoEnds(
                        Text(
                          p.name,
                          style: serif.copyWith(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: _ink,
                          ),
                        ),
                        p.link.trim(),
                      ),
                      if (p.technologies.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(
                            p.technologies.join(', '),
                            style: serif.copyWith(
                              fontSize: 11,
                              fontStyle: FontStyle.italic,
                              color: palette.primary,
                            ),
                          ),
                        ),
                      if (p.description.trim().isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            p.description,
                            style: serif.copyWith(
                              fontSize: 11.2,
                              color: _body,
                              height: 1.65,
                            ),
                          ),
                        ),
                      ...cleanBullets(p.bullets).map(
                        (b) => buildBulletRow(
                          b,
                          palette.darker,
                          indent: 4,
                          textStyle: serif.copyWith(
                            fontSize: 11.2,
                            color: _body,
                            height: 1.65,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],

            if (s.education.isNotEmpty) ...[
              heading('EDUCATION'),
              ...s.education.map(
                (edu) => Padding(
                  padding: const EdgeInsets.only(bottom: 9),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      twoEnds(
                        Text(
                          edu.institution,
                          style: serif.copyWith(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: _ink,
                          ),
                        ),
                        formatDateRange(edu.startDate, edu.endDate, false),
                      ),
                      if (educationLine(edu).isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(
                            educationLine(edu),
                            style: serif.copyWith(
                              fontSize: 11.5,
                              fontStyle: FontStyle.italic,
                              color: _body,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],

            if (s.skills.isNotEmpty) ...[
              heading('CORE COMPETENCIES'),
              ...s.skills.map(
                (sg) => Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: RichText(
                    text: TextSpan(
                      children: [
                        TextSpan(
                          text: '${sg.category}: ',
                          style: serif.copyWith(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: _ink,
                            height: 1.6,
                          ),
                        ),
                        TextSpan(
                          text: sg.items.join(', '),
                          style: serif.copyWith(
                            fontSize: 11.2,
                            color: _body,
                            height: 1.6,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],

            if (s.certs.isNotEmpty) ...[
              heading('CERTIFICATIONS'),
              ...s.certs.map(
                (c) => Padding(
                  padding: const EdgeInsets.only(bottom: 5),
                  child: twoEnds(
                    RichText(
                      text: TextSpan(
                        children: [
                          TextSpan(
                            text: c.name,
                            style: serif.copyWith(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: _ink,
                            ),
                          ),
                          if (c.issuer.trim().isNotEmpty)
                            TextSpan(
                              text: ' — ${c.issuer}',
                              style: serif.copyWith(
                                fontSize: 11.2,
                                fontStyle: FontStyle.italic,
                                color: _body,
                              ),
                            ),
                        ],
                      ),
                    ),
                    c.date.trim(),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
