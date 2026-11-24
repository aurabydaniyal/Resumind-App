import 'package:flutter/material.dart';

import '../../config/theme.dart';
import '../../models/resume_model.dart';
import 'template_helpers.dart';

/// Minimal: airy typographic layout where every section carries a small
/// label in a left gutter and its content in a wide right column.
class MinimalResumeTemplate extends StatelessWidget {
  final ResumeModel data;
  final ResumeThemePalette palette;

  const MinimalResumeTemplate({
    super.key,
    required this.data,
    required this.palette,
  });

  static const _ink = Color(0xFF0F172A);
  static const _body = Color(0xFF475569);
  static const _muted = Color(0xFF94A3B8);

  Widget _section(String label, Widget content) {
    return Padding(
      padding: const EdgeInsets.only(top: 26),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 128,
            child: Padding(
              padding: const EdgeInsets.only(top: 2, right: 12),
              child: Text(
                label.toUpperCase(),
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 2.0,
                  color: palette.primary,
                ),
              ),
            ),
          ),
          Expanded(child: content),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = ResumeSections.from(data);

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: kA4Height),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(54, 56, 54, 48),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Container(width: 36, height: 4, color: palette.primary),
            const SizedBox(height: 18),
            Text(
              s.name,
              style: const TextStyle(
                fontSize: 38,
                fontWeight: FontWeight.w300,
                color: _ink,
                letterSpacing: -1.2,
                height: 1.05,
              ),
            ),
            if (s.role.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                s.role,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: palette.primary,
                  letterSpacing: 0.2,
                ),
              ),
            ],
            if (s.contacts.isNotEmpty) ...[
              const SizedBox(height: 14),
              Wrap(
                spacing: 18,
                runSpacing: 4,
                children: s.contacts
                    .map(
                      (c) => Text(
                        c,
                        style: const TextStyle(fontSize: 11.2, color: _body),
                      ),
                    )
                    .toList(),
              ),
            ],
            const SizedBox(height: 22),
            Container(height: 1, color: const Color(0xFFE2E8F0)),

            if (s.hasSummary)
              _section(
                'Profile',
                Text(
                  s.summary,
                  style: const TextStyle(fontSize: 12.6, color: _body, height: 1.7),
                ),
              ),

            if (s.experience.isNotEmpty)
              _section(
                'Experience',
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: s.experience.map((exp) {
                    final range =
                        formatDateRange(exp.startDate, exp.endDate, exp.current);
                    final bullets = cleanBullets(exp.bullets);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            exp.role.isEmpty ? exp.company : exp.role,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: _ink,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            [
                              if (exp.role.isNotEmpty) exp.company,
                              exp.location,
                              range,
                            ].where((e) => e.trim().isNotEmpty).join('  ·  '),
                            style: const TextStyle(
                              fontSize: 11.4,
                              color: _muted,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          if (bullets.isNotEmpty) const SizedBox(height: 7),
                          ...bullets.map((b) => buildBulletRow(b, palette.primary)),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),

            if (s.projects.isNotEmpty)
              _section(
                'Projects',
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: s.projects.map((p) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            p.name,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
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
                                    .join('  ·  '),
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
                                  height: 1.55,
                                ),
                              ),
                            ),
                          ...cleanBullets(p.bullets)
                              .map((b) => buildBulletRow(b, palette.primary)),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),

            if (s.skills.isNotEmpty)
              _section(
                'Skills',
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: s.skills.map((sg) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            sg.category,
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: _ink,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            sg.items.join('  /  '),
                            style: const TextStyle(
                              fontSize: 12,
                              color: _body,
                              height: 1.55,
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),

            if (s.education.isNotEmpty)
              _section(
                'Education',
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: s.education.map((edu) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            edu.institution,
                            style: const TextStyle(
                              fontSize: 13.2,
                              fontWeight: FontWeight.w700,
                              color: _ink,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            [
                              educationLine(edu),
                              formatDateRange(edu.startDate, edu.endDate, false),
                            ].where((e) => e.isNotEmpty).join('  ·  '),
                            style: const TextStyle(fontSize: 11.6, color: _body),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),

            if (s.certs.isNotEmpty)
              _section(
                'Certifications',
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: s.certs.map((c) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: RichText(
                        text: TextSpan(
                          children: [
                            TextSpan(
                              text: c.name,
                              style: const TextStyle(
                                fontSize: 12.2,
                                fontWeight: FontWeight.w700,
                                color: _ink,
                              ),
                            ),
                            TextSpan(
                              text: [c.issuer, c.date]
                                  .where((e) => e.trim().isNotEmpty)
                                  .map((e) => '  ·  $e')
                                  .join(),
                              style: const TextStyle(fontSize: 11.6, color: _muted),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
