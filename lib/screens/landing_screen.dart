import 'package:flutter/material.dart';
import '../config/app_icons.dart';
import 'package:provider/provider.dart';

import '../config/theme.dart';
import '../models/demo_resume_data.dart';
import '../providers/auth_provider.dart';
import '../widgets/a4_resume_viewport.dart';
import '../widgets/color_picker_modal.dart';
import '../widgets/glass_panel.dart';
import '../widgets/hero_visual_painter.dart';
import '../widgets/navbar_drawer.dart';

class LandingScreen extends StatefulWidget {
  const LandingScreen({super.key});

  @override
  State<LandingScreen> createState() => _LandingScreenState();
}

class _LandingScreenState extends State<LandingScreen> {
  String _selectedTemplate = 'modern';
  String _accentColor = '#2563eb';
  int? _openFaqIndex = 0;

  static const _rubricItems = [
    (
      title: 'Content & Relevance',
      pts: '25 pts',
      desc:
          'Measures direct role fit, domain depth, and relevance of experience to your target job title.',
      icon: LucideIcons.target,
    ),
    (
      title: 'Impact & Clarity',
      pts: '20 pts',
      desc:
          'Scores action-verb strength, quantified achievements, and concise scannable bullet phrasing.',
      icon: LucideIcons.trendingUp,
    ),
    (
      title: 'Skills & Job Alignment',
      pts: '20 pts',
      desc:
          'Maps your technical and domain keywords against real recruiter screening criteria and job posts.',
      icon: LucideIcons.cpu,
    ),
    (
      title: 'Structure & Readability',
      pts: '15 pts',
      desc:
          'Checks hierarchy, section ordering, whitespace balance, and ATS parser friendliness.',
      icon: LucideIcons.layoutTemplate,
    ),
    (
      title: 'Completeness & Consistency',
      pts: '10 pts',
      desc:
          'Audits timeline continuity, contact metadata, date formatting, and missing essentials.',
      icon: LucideIcons.checkCircle2,
    ),
    (
      title: 'Language & Grammar',
      pts: '10 pts',
      desc:
          'Verifies executive tone, active voice, tense consistency, and zero typographical friction.',
      icon: LucideIcons.feather,
    ),
  ];

  static const _faqs = [
    (
      q: 'Does Resumind AI ever invent fake metrics or jobs on my resume?',
      a: 'Never. Our strict Truthfulness Protocol forbids fabricating experience, numbers, or degrees. When impact metrics are missing, AI Coach asks you targeted questions so you stay 100% authentic.',
    ),
    (
      q: 'Are exported PDFs ATS-parseable selectable text?',
      a: 'Yes! Every resume exported from our Builder is compiled as a genuine vector A4 PDF with real selectable text—never a blurry screenshot image.',
    ),
    (
      q: 'How does the weekly free usage quota work?',
      a: 'Every account receives 10 new resume builds and 10 AI ATS resume analyses per week, automatically resetting every 7 days. Editing and exporting existing resumes is always unlimited.',
    ),
    (
      q: 'Are my uploaded PDF/DOCX resume files stored on servers?',
      a: 'Your uploaded PDF, DOCX, and TXT files are parsed locally on your device into text before analysis, keeping your original files private.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final previewData = kDemoResumeData.copyWith(
      selectedTemplate: _selectedTemplate,
      accentColor: _accentColor,
    );
    final activeAccent = parseHexColor(_accentColor);

    return Scaffold(
      backgroundColor: AppColors.space950,
      appBar: const ResumindAppBar(currentRoute: '/'),
      endDrawer: const ResumindDrawer(currentRoute: '/'),
      body: HeroVisualBackground(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 22, 16, 44),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // EYEBROW PILL
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.7),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.16),
                      ),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          LucideIcons.sparkles,
                          size: 14,
                          color: AppColors.electric400,
                        ),
                        SizedBox(width: 7),
                        Flexible(
                          child: Text(
                            'Real AI Resume Intelligence — No Fabricated Credentials',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: AppColors.slate200,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Space reserved so the 3D globe backdrop reads clearly.
                  const SizedBox(height: 236),

                  // HEADLINE
                  const Text(
                    'Analyze, Optimize, and Build',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
                      height: 1.14,
                      letterSpacing: -0.9,
                    ),
                  ),
                  ShaderMask(
                    shaderCallback: (bounds) => const LinearGradient(
                      colors: [
                        Color(0xFFFFFFFF),
                        AppColors.electric400,
                        AppColors.electric500,
                      ],
                    ).createShader(bounds),
                    child: const Text(
                      'High-Impact Resumes with AI',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 30,
                        fontWeight: FontWeight.w800,
                        height: 1.18,
                        letterSpacing: -0.9,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 6),
                    child: Text(
                      'Get a transparent 100-point ATS breakdown, honest bullet upgrades, and export selectable-text A4 vector resumes across 5 recruiter-tested templates.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.slate400,
                        fontSize: 14.5,
                        height: 1.6,
                      ),
                    ),
                  ),
                  const SizedBox(height: 26),

                  // DUAL CTA BUTTONS
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 460),
                    child: Row(
                      children: auth.isAuthenticated
                          ? [
                              Expanded(
                                child: Btn3D(
                                  height: 50,
                                  fullWidth: true,
                                  padding: const EdgeInsets.symmetric(horizontal: 12),
                                  onPressed: () => Navigator.of(context)
                                      .pushNamed('/dashboard'),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(LucideIcons.layoutDashboard, size: 16),
                                      SizedBox(width: 7),
                                      Flexible(
                                        child: Text(
                                          'Open Dashboard',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: SecondaryGlassBtn(
                                  icon: LucideIcons.fileEdit,
                                  label: 'Resume Builder',
                                  height: 50,
                                  fullWidth: true,
                                  onPressed: () =>
                                      Navigator.of(context).pushNamed('/builder'),
                                ),
                              ),
                            ]
                          : [
                              Expanded(
                                child: Btn3D(
                                  height: 50,
                                  fullWidth: true,
                                  padding: const EdgeInsets.symmetric(horizontal: 12),
                                  onPressed: () => Navigator.of(context)
                                      .pushNamed('/register'),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(LucideIcons.rocket, size: 16),
                                      SizedBox(width: 7),
                                      Flexible(
                                        child: Text(
                                          'Get Started Free',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: SecondaryGlassBtn(
                                  icon: LucideIcons.logIn,
                                  label: 'Sign In to Account',
                                  height: 50,
                                  fullWidth: true,
                                  onPressed: () =>
                                      Navigator.of(context).pushNamed('/login'),
                                ),
                              ),
                            ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // STATS STRIP
                  GlassPanel(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 16,
                    ),
                    borderRadius: 18,
                    child: Row(
                      children: [
                        const Expanded(
                          child: _HeroStatItem(value: '100-Pt', label: 'ATS Rubric'),
                        ),
                        Container(
                          width: 1,
                          height: 30,
                          color: Colors.white.withValues(alpha: 0.10),
                        ),
                        const Expanded(
                          child: _HeroStatItem(
                            value: '5 A4',
                            label: 'Vector Templates',
                          ),
                        ),
                        Container(
                          width: 1,
                          height: 30,
                          color: Colors.white.withValues(alpha: 0.10),
                        ),
                        const Expanded(
                          child: _HeroStatItem(value: '10 / wk', label: 'Free Quota'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),

                  // TRUST BADGES
                  const Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: [
                      _TrustBadge(
                        icon: LucideIcons.gauge,
                        label: '100-Point Transparent Rubric',
                      ),
                      _TrustBadge(
                        icon: LucideIcons.fileCheck2,
                        label: 'Selectable-Text Vector PDFs',
                      ),
                      _TrustBadge(
                        icon: LucideIcons.shieldCheck,
                        label: 'Zero Server Stored Files',
                      ),
                      _TrustBadge(
                        icon: LucideIcons.badgeCheck,
                        label: 'Truthfulness Protocol',
                      ),
                    ],
                  ),
                  const SizedBox(height: 48),

                  // MODULES
                  const _SectionHeading(
                    eyebrow: 'TWO PURPOSE-BUILT ENGINES',
                    title: 'Everything You Need to Land Interviews',
                    subtitle:
                        'Analyze your existing resume with surgical precision or craft a brand-new A4 masterpiece.',
                  ),
                  const SizedBox(height: 20),

                  _ModuleCard(
                    tag: 'MODULE 1 • ATS ENGINE',
                    title: 'AI Resume Analyzer',
                    icon: LucideIcons.fileSearch,
                    description:
                        'Upload a PDF, DOCX, or TXT file—or paste your resume—for an evidence-backed 100-point ATS intelligence report tailored to your target role.',
                    bullets: const [
                      '6-category transparent scoring rubric with detailed explanations',
                      'Missing job description keyword gap detection & placement advice',
                      'Severity-ranked critical issues, warnings, and actionable fixes',
                      'Before & after ATS bullet point rewrites with one-tap copy',
                    ],
                    ctaIcon: LucideIcons.fileSearch,
                    ctaLabel: 'Test Your Resume',
                    onTap: () => Navigator.of(context).pushNamed(
                      auth.isAuthenticated ? '/analyzer' : '/register',
                    ),
                  ),
                  const SizedBox(height: 16),
                  _ModuleCard(
                    tag: 'MODULE 2 • A4 STUDIO',
                    title: 'A4 Resume Builder Studio',
                    icon: LucideIcons.fileEdit,
                    description:
                        'Design recruiter-ready resumes with real-time A4 sheet previews, 5 custom templates, custom accent palettes, and built-in truthful AI Coaching.',
                    bullets: const [
                      '5 crisp A4 layouts: Modern, Classic, Minimal, Executive & Creative',
                      'Popup color studio with 8 presets + unlimited custom hex shades',
                      'Integrated AI Coach for summary & bullet refinement proposals',
                      'Instant selectable-text vector A4 PDF generation & sharing',
                    ],
                    ctaIcon: LucideIcons.sparkles,
                    ctaLabel: 'Launch Builder',
                    onTap: () => Navigator.of(context).pushNamed(
                      auth.isAuthenticated ? '/builder' : '/register',
                    ),
                  ),
                  const SizedBox(height: 48),

                  // INTERACTIVE A4 SHOWCASE
                  const _SectionHeading(
                    eyebrow: 'INTERACTIVE A4 SHOWCASE',
                    title: 'Switch Templates & Accent Shades Live',
                    subtitle:
                        'True proportional A4 sheet scaling—exactly how recruiters and ATS scanners see your exported PDF.',
                  ),
                  const SizedBox(height: 18),
                  GlassPanel(
                    padding: const EdgeInsets.all(14),
                    glowColor: activeAccent,
                    borderColor: Colors.white.withValues(alpha: 0.12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: TemplateSelectorRow(
                                selectedTemplate: _selectedTemplate,
                                onSelected: (t) =>
                                    setState(() => _selectedTemplate = t),
                              ),
                            ),
                            const SizedBox(width: 8),
                            ColorPickerTriggerButton(
                              currentHex: _accentColor,
                              onColorSelected: (hex) =>
                                  setState(() => _accentColor = hex),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.space950,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.08),
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 9,
                                height: 9,
                                decoration: BoxDecoration(
                                  color: activeAccent,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.4),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Live A4 Preview • ${_selectedTemplate.toUpperCase()}',
                                style: const TextStyle(
                                  color: AppColors.slate200,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.4,
                                ),
                              ),
                              const Spacer(),
                              Text(
                                _accentColor.toUpperCase(),
                                style: const TextStyle(
                                  color: AppColors.slate500,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        A4ResumeViewport(data: previewData),
                      ],
                    ),
                  ),
                  const SizedBox(height: 48),

                  // RUBRIC GRID
                  const _SectionHeading(
                    eyebrow: 'TRANSPARENT 100-POINT SCORING',
                    title: '6-Category ATS Scoring Rubric',
                    subtitle:
                        'No black-box magic numbers—every point is explained with direct evidence from your resume.',
                  ),
                  const SizedBox(height: 18),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final twoCol = constraints.maxWidth >= 520;
                      return GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _rubricItems.length,
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: twoCol ? 2 : 1,
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 12,
                          mainAxisExtent: 160,
                        ),
                        itemBuilder: (_, idx) {
                          final item = _rubricItems[idx];
                          return GlassPanel(
                            fillColor: AppColors.space900,
                            padding: const EdgeInsets.all(16),
                            borderRadius: 18,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    _IconWell(icon: item.icon, size: 36),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        item.title,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 13.8,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 9,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.electric600
                                            .withValues(alpha: 0.16),
                                        borderRadius: BorderRadius.circular(999),
                                        border: Border.all(
                                          color: AppColors.electric500
                                              .withValues(alpha: 0.40),
                                        ),
                                      ),
                                      child: Text(
                                        item.pts,
                                        style: const TextStyle(
                                          color: AppColors.electric400,
                                          fontSize: 10.8,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  item.desc,
                                  maxLines: 3,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: AppColors.slate400,
                                    fontSize: 12.4,
                                    height: 1.5,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      );
                    },
                  ),
                  const SizedBox(height: 40),

                  // TRUTHFULNESS PROTOCOL BANNER
                  GlassPanel(
                    fillColor: AppColors.space900,
                    glowColor: AppColors.electric500,
                    padding: const EdgeInsets.all(22),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const _IconWell(icon: LucideIcons.shieldCheck, size: 46),
                            const SizedBox(width: 12),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'ZERO HALLUCINATION PLEDGE',
                                    style: TextStyle(
                                      color: AppColors.electric400,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 1.2,
                                    ),
                                  ),
                                  SizedBox(height: 3),
                                  Text(
                                    'The Resumind Truthfulness Protocol',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 17.5,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -0.3,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        const Text(
                          'Most AI tools hallucinate fake revenue numbers and non-existent certifications that collapse during technical interviews. Resumind AI strengthens your real achievements, highlights gaps honestly, and prompts you for verified metrics.',
                          style: TextStyle(
                            color: AppColors.slate400,
                            fontSize: 13.3,
                            height: 1.58,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 44),

                  // FAQ SECTION
                  const _SectionHeading(
                    eyebrow: 'FREQUENTLY ASKED QUESTIONS',
                    title: 'Clear Answers, Zero Surprises',
                    subtitle:
                        'Everything about privacy, ATS PDF formatting, and weekly quotas.',
                  ),
                  const SizedBox(height: 18),
                  ...List.generate(_faqs.length, (i) {
                    final faq = _faqs[i];
                    final isOpen = _openFaqIndex == i;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: GlassPanel(
                        fillColor: AppColors.space900,
                        borderRadius: 16,
                        borderColor: isOpen
                            ? AppColors.electric500.withValues(alpha: 0.55)
                            : Colors.white.withValues(alpha: 0.10),
                        padding: EdgeInsets.zero,
                        child: InkWell(
                          onTap: () => setState(
                            () => _openFaqIndex = isOpen ? null : i,
                          ),
                          borderRadius: BorderRadius.circular(16),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        faq.q,
                                        style: TextStyle(
                                          color: isOpen
                                              ? Colors.white
                                              : AppColors.slate200,
                                          fontSize: 13.8,
                                          fontWeight: FontWeight.w700,
                                          height: 1.35,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Container(
                                      width: 28,
                                      height: 28,
                                      decoration: BoxDecoration(
                                        color: isOpen
                                            ? AppColors.electric600
                                                .withValues(alpha: 0.22)
                                            : AppColors.space950,
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(
                                          color: Colors.white
                                              .withValues(alpha: 0.10),
                                        ),
                                      ),
                                      child: Icon(
                                        isOpen
                                            ? LucideIcons.chevronUp
                                            : LucideIcons.chevronDown,
                                        size: 16,
                                        color: AppColors.electric400,
                                      ),
                                    ),
                                  ],
                                ),
                                if (isOpen) ...[
                                  const SizedBox(height: 10),
                                  Text(
                                    faq.a,
                                    style: const TextStyle(
                                      color: AppColors.slate400,
                                      fontSize: 13,
                                      height: 1.56,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                  const SizedBox(height: 30),

                  // FOOTER
                  GlassPanel(
                    fillColor: AppColors.space900,
                    borderRadius: 20,
                    padding: const EdgeInsets.symmetric(
                      vertical: 24,
                      horizontal: 18,
                    ),
                    child: const Column(
                      children: [
                        ResumindBrandLogo(iconSize: 36, fontSize: 17),
                        SizedBox(height: 10),
                        Text(
                          'Precision AI Resume Intelligence & A4 Builder Studio',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppColors.slate500,
                            fontSize: 12.2,
                          ),
                        ),
                        SizedBox(height: 16),
                        ByDaniyalBadge(
                          label: 'Developed by Daniyal',
                          compact: false,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Bordered black icon tile with a blue glyph.
class _IconWell extends StatelessWidget {
  final IconData icon;
  final double size;

  const _IconWell({required this.icon, this.size = 48});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.space950,
        borderRadius: BorderRadius.circular(size * 0.3),
        border: Border.all(color: AppColors.electric500.withValues(alpha: 0.40)),
        boxShadow: [
          BoxShadow(
            color: AppColors.electric500.withValues(alpha: 0.14),
            blurRadius: 14,
          ),
        ],
      ),
      child: Icon(icon, color: AppColors.electric400, size: size * 0.46),
    );
  }
}

class _ModuleCard extends StatelessWidget {
  final String tag;
  final String title;
  final IconData icon;
  final String description;
  final List<String> bullets;
  final IconData ctaIcon;
  final String ctaLabel;
  final VoidCallback onTap;

  const _ModuleCard({
    required this.tag,
    required this.title,
    required this.icon,
    required this.description,
    required this.bullets,
    required this.ctaIcon,
    required this.ctaLabel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GlassPanel(
      fillColor: AppColors.space900,
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _IconWell(icon: icon),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tag,
                      style: const TextStyle(
                        color: AppColors.electric400,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.1,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            description,
            style: const TextStyle(
              color: AppColors.slate400,
              fontSize: 13.5,
              height: 1.58,
            ),
          ),
          const SizedBox(height: 16),
          Container(height: 1, color: Colors.white.withValues(alpha: 0.07)),
          const SizedBox(height: 14),
          for (final b in bullets) _CheckItem(b),
          const SizedBox(height: 10),
          Btn3D(
            fullWidth: true,
            onPressed: onTap,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(ctaIcon, size: 16),
                const SizedBox(width: 8),
                Text(ctaLabel),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroStatItem extends StatelessWidget {
  final String value;
  final String label;

  const _HeroStatItem({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.4,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: AppColors.slate500,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _TrustBadge extends StatelessWidget {
  final IconData icon;
  final String label;

  const _TrustBadge({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.75),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: AppColors.electric400),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.slate200,
              fontSize: 11.4,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  final String eyebrow;
  final String title;
  final String subtitle;

  const _SectionHeading({
    required this.eyebrow,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 18, height: 1, color: AppColors.electric500),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                eyebrow,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.electric400,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.5,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Container(width: 18, height: 1, color: AppColors.electric500),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 24,
            fontWeight: FontWeight.w800,
            height: 1.2,
            letterSpacing: -0.6,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          subtitle,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: AppColors.slate400,
            fontSize: 13.2,
            height: 1.5,
          ),
        ),
      ],
    );
  }
}

class _CheckItem extends StatelessWidget {
  final String text;
  const _CheckItem(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 2),
            child: Icon(
              LucideIcons.checkCircle2,
              size: 15,
              color: AppColors.electric400,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                color: AppColors.slate200,
                fontSize: 13,
                height: 1.42,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
