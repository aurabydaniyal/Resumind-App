import 'package:flutter/material.dart';

import '../../config/theme.dart';
import '../../models/resume_model.dart';
import 'template_helpers.dart';

/// Executive: bold full-width header band, a wide experience column and a
/// tinted aside holding skills, education and certifications.
class ExecutiveResumeTemplate extends StatelessWidget {
  final ResumeModel data;
  final ResumeThemePalette palette;

  const ExecutiveResumeTemplate({
    super.key,
    required this.data,
    required this.palette,
  });

  static const _ink = Color(0xFF0F172A);
  static const _body = Color(0xFF334155);
  static const _muted = Color(0xFF64748B);

  @override
  Widget build(BuildContext context) {
    final s = ResumeSections.from(data);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _header(s),
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: kA4Height - 190),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  flex: 63,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(40, 8, 30, 36),
                    child: _main(s),
                  ),
                ),
                Expanded(
                  flex: 37,
                  child: Container(
                    color: palette.lightBg.withValues(alpha: 0.7),
                    padding: const EdgeInsets.fromLTRB(24, 8, 28, 36),
                    child: _aside(s),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _header(ResumeSections s) {
    return Container(
      padding: const EdgeInsets.fromLTRB(44, 44, 44, 26),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [palette.darker, palette.dark],
        ),
        border: Border(bottom: BorderSide(color: palette.primary, width: 5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            s.name.toUpperCase(),
            style: const TextStyle(
              fontSize: 31,
              fontWeight: FontWeight.w800,
              color: Colors.white,
              letterSpacing: 2.4,
              height: 1.1,
            ),
          ),
          if (s.role.isNotEmpty) ...[
            const SizedBox(height: 9),
            Text(
              s.role,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: palette.borderLight,
                letterSpacing: 0.6,
              ),
            ),
          ],
          if (s.contacts.isNotEmpty) ...[
            const SizedBox(height: 16),
            Wrap(
              spacing: 18,
              runSpacing: 5,
              children: s.contacts
                  .map(
                    (c) => Text(
                      c,
                      style: TextStyle(
                        fontSize: 11.2,
                        color: Colors.white.withValues(alpha: 0.88),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ],
        ],
      ),
    );
  }

  Widget _heading(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 11),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              letterSpacing: 2.0,
              color: palette.darker,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Container(width: 30, height: 3, color: palette.primary),
              Expanded(
                child: Container(height: 1, color: palette.borderLight),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _main(ResumeSections s) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (s.hasSummary) ...[
          _heading('EXECUTIVE SUMMARY'),
          Text(
            s.summary,
            style: const TextStyle(fontSize: 12.4, color: _body, height: 1.62),
          ),
        ],
        if (s.experience.isNotEmpty) ...[
          _heading('PROFESSIONAL EXPERIENCE'),
          ...s.experience.map((exp) {
            final range = formatDateRange(exp.startDate, exp.endDate, exp.current);
            final bullets = cleanBullets(exp.bullets);
            return Padding(
              padding: const EdgeInsets.only(bottom: 17),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    exp.role.isEmpty ? exp.company : exp.role,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: _ink,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          [if (exp.role.isNotEmpty) exp.company, exp.location]
                              .where((e) => e.trim().isNotEmpty)
                              .join('  •  '),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: palette.primary,
                          ),
                        ),
                      ),
                      if (range.isNotEmpty) ...[
                        const SizedBox(width: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: palette.lightBg,
                            borderRadius: BorderRadius.circular(3),
                          ),
                          child: Text(
                            range,
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: palette.dark,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (bullets.isNotEmpty) const SizedBox(height: 7),
                  ...bullets.map((b) => buildBulletRow(b, palette.primary)),
                ],
              ),
            );
          }),
        ],
        if (s.projects.isNotEmpty) ...[
          _heading('KEY INITIATIVES'),
          ...s.projects.map(
            (p) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    p.name,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: _ink,
                    ),
                  ),
                  if ([p.technologies.join(', '), p.link]
                      .any((e) => e.trim().isNotEmpty))
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        [p.technologies.join(', '), p.link]
                            .where((e) => e.trim().isNotEmpty)
                            .join('  •  '),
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
                          color: _body,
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
        ],
      ],
    );
  }

  Widget _aside(ResumeSections s) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (s.skills.isNotEmpty) ...[
          _heading('EXPERTISE'),
          ...s.skills.map(
            (sg) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    sg.category,
                    style: TextStyle(
                      fontSize: 11.2,
                      fontWeight: FontWeight.w800,
                      color: palette.dark,
                    ),
                  ),
                  const SizedBox(height: 5),
                  ...sg.items.map(
                    (item) => Padding(
                      padding: const EdgeInsets.only(bottom: 3),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 5, right: 8),
                            child: Container(
                              width: 5,
                              height: 5,
                              color: palette.primary,
                            ),
                          ),
                          Expanded(
                            child: Text(
                              item,
                              style: const TextStyle(
                                fontSize: 11.6,
                                color: _body,
                                height: 1.35,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
        if (s.education.isNotEmpty) ...[
          _heading('EDUCATION'),
          ...s.education.map(
            (edu) => Padding(
              padding: const EdgeInsets.only(bottom: 11),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    edu.institution,
                    style: const TextStyle(
                      fontSize: 12.2,
                      fontWeight: FontWeight.w800,
                      color: _ink,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    educationLine(edu),
                    style: const TextStyle(fontSize: 11.2, color: _body, height: 1.35),
                  ),
                  if (formatDateRange(edu.startDate, edu.endDate, false).isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        formatDateRange(edu.startDate, edu.endDate, false),
                        style: const TextStyle(
                          fontSize: 10.6,
                          color: _muted,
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
          _heading('CERTIFICATIONS'),
          ...s.certs.map(
            (c) => Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    c.name,
                    style: const TextStyle(
                      fontSize: 11.6,
                      fontWeight: FontWeight.w800,
                      color: _ink,
                      height: 1.3,
                    ),
                  ),
                  if ([c.issuer, c.date].any((e) => e.trim().isNotEmpty))
                    Text(
                      [c.issuer, c.date].where((e) => e.trim().isNotEmpty).join(' • '),
                      style: const TextStyle(fontSize: 10.8, color: _muted),
                    ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}
