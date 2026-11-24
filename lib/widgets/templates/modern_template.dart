import 'package:flutter/material.dart';

import '../../config/theme.dart';
import '../../models/resume_model.dart';
import 'template_helpers.dart';

/// Modern: deep accent sidebar (contact, skills, education, certs) with a
/// clean main column for name, summary, experience and projects.
class ModernResumeTemplate extends StatelessWidget {
  final ResumeModel data;
  final ResumeThemePalette palette;

  const ModernResumeTemplate({
    super.key,
    required this.data,
    required this.palette,
  });

  @override
  Widget build(BuildContext context) {
    final s = ResumeSections.from(data);

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: kA4Height),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              width: 254,
              padding: const EdgeInsets.fromLTRB(26, 46, 24, 36),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [palette.darker, palette.dark.withValues(alpha: 1)],
                ),
              ),
              child: _buildSidebar(s),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(34, 46, 40, 36),
                child: _buildMain(s),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sideHeading(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 10),
      child: Row(
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 2.0,
              color: Colors.white,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Container(height: 1, color: Colors.white.withValues(alpha: 0.28)),
          ),
        ],
      ),
    );
  }

  Widget _buildSidebar(ResumeSections s) {
    final soft = Colors.white.withValues(alpha: 0.86);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Monogram
        Container(
          width: 58,
          height: 58,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            color: Colors.white.withValues(alpha: 0.12),
            border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
          ),
          child: Text(
            initialsOf(s.name),
            style: const TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.w800,
              color: Colors.white,
              letterSpacing: 1,
            ),
          ),
        ),
        if (s.contacts.isNotEmpty) ...[
          _sideHeading('CONTACT'),
          ...s.contacts.map(
            (c) => Padding(
              padding: const EdgeInsets.only(bottom: 7),
              child: Text(
                c,
                style: TextStyle(fontSize: 11.3, color: soft, height: 1.4),
              ),
            ),
          ),
        ],
        if (s.skills.isNotEmpty) ...[
          _sideHeading('SKILLS'),
          ...s.skills.map(
            (sg) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    sg.category.toUpperCase(),
                    style: TextStyle(
                      fontSize: 9.8,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.1,
                      color: palette.borderLight,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 5,
                    runSpacing: 5,
                    children: sg.items
                        .map(
                          (skill) => Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3.5,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(5),
                              color: Colors.white.withValues(alpha: 0.10),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.24),
                              ),
                            ),
                            child: Text(
                              skill,
                              style: const TextStyle(
                                fontSize: 10.8,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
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
        ],
        if (s.education.isNotEmpty) ...[
          _sideHeading('EDUCATION'),
          ...s.education.map(
            (edu) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    edu.institution,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    educationLine(edu),
                    style: TextStyle(fontSize: 11, color: soft, height: 1.35),
                  ),
                  if (formatDateRange(edu.startDate, edu.endDate, false).isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        formatDateRange(edu.startDate, edu.endDate, false),
                        style: TextStyle(
                          fontSize: 10.5,
                          color: palette.borderLight,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
        if (s.certs.isNotEmpty) ...[
          _sideHeading('CERTIFICATIONS'),
          ...s.certs.map(
            (c) => Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    c.name,
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                      height: 1.3,
                    ),
                  ),
                  if ([c.issuer, c.date].any((e) => e.trim().isNotEmpty))
                    Text(
                      [c.issuer, c.date].where((e) => e.trim().isNotEmpty).join(' • '),
                      style: TextStyle(fontSize: 10.5, color: soft),
                    ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _mainHeading(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 12),
      child: Row(
        children: [
          Container(width: 4, height: 15, color: palette.primary),
          const SizedBox(width: 9),
          Text(
            title,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.8,
              color: palette.darker,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(child: Container(height: 1, color: palette.borderLight)),
        ],
      ),
    );
  }

  Widget _buildMain(ResumeSections s) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          s.name,
          style: TextStyle(
            fontSize: 32,
            fontWeight: FontWeight.w800,
            color: palette.darker,
            letterSpacing: -0.8,
            height: 1.08,
          ),
        ),
        if (s.role.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            s.role.toUpperCase(),
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 2.2,
              color: palette.primary,
            ),
          ),
        ],
        const SizedBox(height: 14),
        Container(width: 54, height: 3.5, color: palette.primary),
        if (s.hasSummary) ...[
          _mainHeading('PROFILE'),
          Text(
            s.summary,
            style: const TextStyle(
              fontSize: 12.6,
              color: Color(0xFF334155),
              height: 1.62,
            ),
          ),
        ],
        if (s.experience.isNotEmpty) ...[
          _mainHeading('EXPERIENCE'),
          ...s.experience.map((exp) {
            final range = formatDateRange(exp.startDate, exp.endDate, exp.current);
            final bullets = cleanBullets(exp.bullets);
            return Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          exp.role.isEmpty ? exp.company : exp.role,
                          style: TextStyle(
                            fontSize: 14.2,
                            fontWeight: FontWeight.w800,
                            color: palette.darker,
                          ),
                        ),
                      ),
                      if (range.isNotEmpty) ...[
                        const SizedBox(width: 10),
                        Text(
                          range,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (companyLine(exp).isNotEmpty && exp.role.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 2, bottom: 6),
                      child: Text(
                        companyLine(exp),
                        style: TextStyle(
                          fontSize: 12.2,
                          fontWeight: FontWeight.w600,
                          color: palette.primary,
                        ),
                      ),
                    ),
                  ...bullets.map((b) => buildBulletRow(b, palette.primary)),
                ],
              ),
            );
          }),
        ],
        if (s.projects.isNotEmpty) ...[
          _mainHeading('PROJECTS'),
          ...s.projects.map(
            (p) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: palette.lightBg.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(8),
                  border: Border(left: BorderSide(color: palette.primary, width: 3)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            p.name,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: palette.darker,
                            ),
                          ),
                        ),
                        if (p.link.trim().isNotEmpty)
                          Flexible(
                            child: Text(
                              p.link,
                              style: TextStyle(
                                fontSize: 10.8,
                                fontWeight: FontWeight.w600,
                                color: palette.primary,
                              ),
                            ),
                          ),
                      ],
                    ),
                    if (p.technologies.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 3),
                        child: Text(
                          p.technologies.join(' • '),
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: palette.primary,
                          ),
                        ),
                      ),
                    if (p.description.trim().isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          p.description,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF334155),
                            height: 1.5,
                          ),
                        ),
                      ),
                    ...cleanBullets(p.bullets)
                        .map((b) => buildBulletRow(b, palette.primary)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
