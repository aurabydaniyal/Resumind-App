import 'package:flutter/material.dart';

import '../config/app_icons.dart';
import '../config/theme.dart';
import '../widgets/glass_panel.dart';
import '../widgets/navbar_drawer.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const _LegalScaffold(
      route: '/privacy',
      icon: LucideIcons.shield,
      title: 'Privacy Policy',
      subtitle: 'How Resumind AI protects your documents, credentials, and career data.',
      sections: [
        (
          heading: '1. Data We Collect',
          body:
              'Resumind AI stores your account name, email address, saved resumes, tailored resume versions, cover letters, saved job listings, and ATS evaluation history so you can access your workspace across sessions.',
        ),
        (
          heading: '2. On-Device Document Extraction',
          body:
              'When you upload a PDF, DOCX, or TXT file in the Resume Builder, ATS Analyzer, or Cover Letter Studio, text extraction occurs locally on your device before only the extracted plain text is transmitted over HTTPS.',
        ),
        (
          heading: '3. Strict Truthfulness & Security',
          body:
              'Session tokens are stored securely on-device using platform encryption. We never sell your personal resume data or share private profiles with third parties.',
        ),
        (
          heading: '4. Data Export & Permanent Deletion',
          body:
              'From Account Settings, you can export your entire workspace as JSON anytime or permanently delete your account and all associated records with password confirmation.',
        ),
      ],
    );
  }
}

class TermsOfServiceScreen extends StatelessWidget {
  const TermsOfServiceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const _LegalScaffold(
      route: '/terms',
      icon: LucideIcons.scale,
      title: 'Terms of Service',
      subtitle: 'Fair-use limits, AI assistance guidelines, and workspace terms.',
      sections: [
        (
          heading: '1. Acceptable Use & Weekly Quotas',
          body:
              'Resumind AI applies a rolling 7-day weekly fair-use quota across resume creations, ATS analyses, AI cover letters, and live job discovery searches based on your active plan tier.',
        ),
        (
          heading: '2. AI-Generated Recommendations',
          body:
              'ATS scores, match breakdowns, tailored resume suggestions, and cover letters are decision-support tools. You remain responsible for reviewing and verifying accuracy before submitting applications.',
        ),
        (
          heading: '3. External Job Listings',
          body:
              'Live job discovery aggregates public job feeds and company ATS boards. Applications open directly on the employer’s original site.',
        ),
        (
          heading: '4. Account Responsibility',
          body:
              'Keep your login credentials confidential and notify support immediately if unauthorized access is suspected.',
        ),
      ],
    );
  }
}

class _LegalScaffold extends StatelessWidget {
  final String route;
  final IconData icon;
  final String title;
  final String subtitle;
  final List<({String heading, String body})> sections;

  const _LegalScaffold({
    required this.route,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.sections,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.space950,
      appBar: ResumindAppBar(currentRoute: route, showBackButton: true),
      endDrawer: ResumindDrawer(currentRoute: route),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 36),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 740),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  GlassPanel(
                    fillColor: AppColors.space850,
                    padding: const EdgeInsets.all(18),
                    borderRadius: 20,
                    glowColor: AppColors.electric600,
                    child: Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: AppColors.electric600.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(13),
                            border: Border.all(
                              color:
                                  AppColors.electric400.withValues(alpha: 0.35),
                            ),
                          ),
                          child:
                              Icon(icon, size: 20, color: AppColors.electric400),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                subtitle,
                                style: const TextStyle(
                                  color: AppColors.slate400,
                                  fontSize: 12.2,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  ...sections.map(
                    (s) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: GlassPanel(
                        fillColor: AppColors.space850,
                        padding: const EdgeInsets.all(16),
                        borderRadius: 16,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.heading,
                              style: const TextStyle(
                                color: AppColors.electric400,
                                fontSize: 14.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              s.body,
                              style: const TextStyle(
                                color: AppColors.slate300,
                                fontSize: 13,
                                height: 1.5,
                              ),
                            ),
                          ],
                        ),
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
}
