import 'package:flutter/material.dart';

import '../../config/theme.dart';
import '../../models/resume_model.dart';
import 'template_helpers.dart';

/// Creative: vivid accent sidebar with monogram avatar and pill skills, plus a
/// main column with a statement summary and a timeline-style experience list.
class CreativeResumeTemplate extends StatelessWidget {
  final ResumeModel data;
  final ResumeThemePalette palette;

  const CreativeResumeTemplate({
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

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: kA4Height),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              width: 246,
              padding: const EdgeInsets.fromLTRB(24, 48, 22, 36),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [palette.primary, palette.dark],
                ),
              ),
              child: _sidebar(s),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(32, 48, 38, 36),
                child: _main(s),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sideHeading(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 26, bottom: 11),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          letterSpacing: 2.2,
          color: Colors.white,
        ),
      ),
    );
  }

  Widget _sidebar(ResumeSections s) {
    final soft = Colors.white.withValues(alpha: 0.9);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Center(
          child: Container(
            width: 104,
            height: 104,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.16),
              border: Border.all(color: Colors.white.withValues(alpha: 0.85), width: 3),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.18),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Text(
              initialsOf(s.name),
              style: const TextStyle(
                fontSize: 36,
                fontWeight: FontWeight.w800,
                color: Colors.white,
                letterSpacing: 1.5,
              ),
            ),
          ),
        ),
        if (s.contacts.isNotEmpty) ...[
          _sideHeading('CONTACT'),
          ...s.contacts.map(
            (c) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 5, right: 9),
                    child: Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      c,
                      style: TextStyle(fontSize: 11.2, color: soft, height: 1.4),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
        if (s.skills.isNotEmpty) ...[
          _sideHeading('SKILLS'),
          ...s.skills.map(
            (sg) => Padding(
              padding: const EdgeInsets.only(bottom: 13),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    sg.category,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: soft,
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
                              horizontal: 9,
                              vertical: 3.5,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Text(
                              skill,
                              style: TextStyle(
                                fontSize: 10.6,
                                fontWeight: FontWeight.w700,
                                color: palette.darker,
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
                      fontWeight: FontWeight.w800,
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
                          color: soft,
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
                      fontWeight: FontWeight.w800,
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

  Widget _heading(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 26, bottom: 13),
      child: Row(
        children: [
          Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              color: palette.lightBg,
              borderRadius: BorderRadius.circular(8),
            ),
            alignment: Alignment.center,
            child: Container(
              width: 9,
              height: 9,
              decoration: BoxDecoration(
                color: palette.primary,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Text(
            title,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.4,
              color: palette.darker,
            ),
          ),
        ],
      ),
    );
  }

  Widget _main(ResumeSections s) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          s.name,
          style: TextStyle(
            fontSize: 34,
            fontWeight: FontWeight.w900,
            color: palette.darker,
            letterSpacing: -1,
            height: 1.05,
          ),
        ),
        if (s.role.isNotEmpty) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: palette.primary,
              borderRadius: BorderRadius.circular(99),
            ),
            child: Text(
              s.role,
              style: const TextStyle(
                fontSize: 12.2,
                fontWeight: FontWeight.w700,
                color: Colors.white,
                letterSpacing: 0.4,
              ),
            ),
          ),
        ],
        if (s.hasSummary) ...[
          const SizedBox(height: 20),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 12, 14, 12),
            decoration: BoxDecoration(
              color: palette.lightBg.withValues(alpha: 0.6),
              borderRadius: const BorderRadius.horizontal(right: Radius.circular(10)),
              border: Border(left: BorderSide(color: palette.primary, width: 4)),
            ),
            child: Text(
              s.summary,
              style: const TextStyle(
                fontSize: 12.4,
                color: _body,
                height: 1.62,
                fontStyle: FontStyle.italic,
              ),
            ),
          ),
        ],
        if (s.experience.isNotEmpty) ...[
          _heading('EXPERIENCE'),
          ...List.generate(s.experience.length, (i) {
            final exp = s.experience[i];
            final isLast = i == s.experience.length - 1;
            final range = formatDateRange(exp.startDate, exp.endDate, exp.current);
            final bullets = cleanBullets(exp.bullets);
            return IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    width: 22,
                    child: Column(
                      children: [
                        Container(
                          width: 12,
                          height: 12,
                          margin: const EdgeInsets.only(top: 3),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            border: Border.all(color: palette.primary, width: 3),
                          ),
                        ),
                        if (!isLast)
                          Expanded(
                            child: Container(width: 2, color: palette.borderLight),
                          ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(bottom: isLast ? 0 : 18),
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
                          const SizedBox(height: 2),
                          Text(
                            [
                              if (exp.role.isNotEmpty) exp.company,
                              exp.location,
                              range,
                            ].where((e) => e.trim().isNotEmpty).join('  •  '),
                            style: TextStyle(
                              fontSize: 11.6,
                              fontWeight: FontWeight.w700,
                              color: palette.primary,
                            ),
                          ),
                          if (bullets.isNotEmpty) const SizedBox(height: 7),
                          ...bullets.map((b) => buildBulletRow(b, palette.primary)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
        if (s.projects.isNotEmpty) ...[
          _heading('PROJECTS'),
          ...s.projects.map(
            (p) => Padding(
              padding: const EdgeInsets.only(bottom: 11),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: palette.borderLight),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      p.name,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: palette.darker,
                      ),
                    ),
                    if (p.technologies.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Wrap(
                          spacing: 5,
                          runSpacing: 5,
                          children: p.technologies
                              .map(
                                (t) => Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 2.5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: palette.lightBg,
                                    borderRadius: BorderRadius.circular(5),
                                  ),
                                  child: Text(
                                    t,
                                    style: TextStyle(
                                      fontSize: 10.4,
                                      fontWeight: FontWeight.w700,
                                      color: palette.dark,
                                    ),
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                      ),
                    if (p.description.trim().isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          p.description,
                          style: const TextStyle(
                            fontSize: 12,
                            color: _body,
                            height: 1.5,
                          ),
                        ),
                      ),
                    if (p.link.trim().isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 5),
                        child: Text(
                          p.link,
                          style: const TextStyle(
                            fontSize: 10.8,
                            color: _muted,
                            fontWeight: FontWeight.w600,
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
