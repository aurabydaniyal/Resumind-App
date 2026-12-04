import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../config/app_icons.dart';
import 'package:provider/provider.dart';

import '../config/theme.dart';
import '../models/analysis_model.dart';
import '../models/cover_letter_model.dart';
import '../models/demo_resume_data.dart';
import '../models/job_model.dart';
import '../models/resume_model.dart';
import '../providers/auth_provider.dart';
import '../services/api_service.dart';
import '../services/pdf_generator_service.dart';
import '../widgets/a4_resume_viewport.dart';
import '../widgets/color_picker_modal.dart';
import '../widgets/glass_panel.dart';
import '../widgets/navbar_drawer.dart';
import '../widgets/resumind_bottom_nav.dart';
import '../widgets/weekly_limit_modal.dart';
import 'analysis_results_screen.dart';
import 'builder_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  List<ResumeModel> _resumes = [];
  List<AnalysisResult> _analyses = [];
  List<CoverLetterModel> _coverLetters = [];
  List<JobModel> _savedJobs = [];
  bool _loading = true;
  String? _error;
  String? _exportingId;

  String _galleryTemplate = 'modern';
  String _galleryColor = '#2563eb';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadAll());
  }

  Future<void> _loadAll() async {
    final auth = context.read<AuthProvider>();
    if (!auth.isAuthenticated) {
      if (mounted) {
        Navigator.of(context).pushNamedAndRemoveUntil('/login', (r) => false);
      }
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      await auth.refreshUser();
      final results = await Future.wait([
        auth.apiService.getResumes(),
        auth.apiService.getAnalyses(),
        auth.apiService.getCoverLetters().catchError((_) => <CoverLetterModel>[]),
        auth.apiService.getSavedJobs().catchError((_) => <JobModel>[]),
      ]);
      if (!mounted) return;
      setState(() {
        _resumes = results[0] as List<ResumeModel>;
        _analyses = results[1] as List<AnalysisResult>;
        _coverLetters = results[2] as List<CoverLetterModel>;
        _savedJobs = results[3] as List<JobModel>;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(
        () => _error =
            'Failed to sync your workspace data. Pull down to retry.',
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _handleNewResume() {
    final quota = context.read<AuthProvider>().weeklyQuota;
    if (quota.isResumeLimitReached) {
      showWeeklyLimitModal(
        context: context,
        limitType: 'resume',
        quota: quota,
      );
      return;
    }
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const BuilderScreen()))
        .then((_) => _loadAll());
  }

  void _handleAnalyzeResume() {
    final quota = context.read<AuthProvider>().weeklyQuota;
    if (quota.isAnalysisLimitReached) {
      showWeeklyLimitModal(
        context: context,
        limitType: 'analysis',
        quota: quota,
      );
      return;
    }
    Navigator.of(context).pushNamed('/analyzer').then((_) => _loadAll());
  }

  Future<void> _exportResumePdf(ResumeModel summary) async {
    if (summary.id == null) return;
    setState(() => _exportingId = summary.id);
    try {
      final api = context.read<AuthProvider>().apiService;
      final fullResume = await api.getResumeById(summary.id!);
      await ResumePdfGenerator.generateAndSharePdf(fullResume);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('PDF export failed: $e')),
      );
    } finally {
      if (mounted) setState(() => _exportingId = null);
    }
  }

  Future<void> _confirmDeleteResume(ResumeModel resume) async {
    if (resume.id == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.space900,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: AppColors.rose500.withValues(alpha: 0.4)),
        ),
        title:
            const Text('Delete Resume?', style: TextStyle(color: Colors.white)),
        content: Text(
          'Permanently delete "${resume.title}"? This action cannot be undone.',
          style: const TextStyle(color: AppColors.slate300),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text(
              'Cancel',
              style: TextStyle(color: AppColors.slate400),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.rose500),
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    try {
      await context.read<AuthProvider>().apiService.deleteResume(resume.id!);
      if (!mounted) return;
      setState(() => _resumes.removeWhere((r) => r.id == resume.id));
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Resume deleted.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }

  int get _averageScore {
    if (_analyses.isEmpty) return 0;
    final sum = _analyses.fold<int>(0, (acc, a) => acc + a.overallScore);
    return (sum / _analyses.length).round();
  }

  Color _scoreColor(int score) {
    if (score >= 80) return AppColors.emerald400;
    if (score >= 60) return AppColors.electric400;
    return AppColors.amber400;
  }

  String _formatDate(String? iso) {
    if (iso == null || iso.isEmpty) return 'Recently';
    final dt = DateTime.tryParse(iso);
    if (dt == null) return 'Recently';
    return DateFormat('MMM d, yyyy').format(dt.toLocal());
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.user;
    final quota = auth.weeklyQuota;
    final demoPreview = kDemoResumeData.copyWith(
      selectedTemplate: _galleryTemplate,
      accentColor: _galleryColor,
    );

    final resumeLeftRatio = quota.resumesLimit > 0
        ? (quota.resumesRemaining / quota.resumesLimit).clamp(0.0, 1.0)
        : 0.0;
    final analysisLeftRatio = quota.analysesLimit > 0
        ? (quota.analysesRemaining / quota.analysesLimit).clamp(0.0, 1.0)
        : 0.0;
    final coverLeftRatio = quota.coverLettersLimit > 0
        ? (quota.coverLettersRemaining / quota.coverLettersLimit).clamp(0.0, 1.0)
        : 0.0;
    final jobSearchLeftRatio = quota.jobSearchesLimit > 0
        ? (quota.jobSearchesRemaining / quota.jobSearchesLimit).clamp(0.0, 1.0)
        : 0.0;

    final resetDateLabel = quota.resetDateTime != null
        ? 'Resets ${DateFormat('MMM d').format(quota.resetDateTime!.toLocal())}'
        : '7-day rolling window';

    return Scaffold(
      backgroundColor: AppColors.space950,
      appBar: const ResumindAppBar(currentRoute: '/dashboard'),
      endDrawer: const ResumindDrawer(currentRoute: '/dashboard'),
      bottomNavigationBar: const ResumindBottomNav(currentRoute: '/dashboard'),
      body: RefreshIndicator(
        color: AppColors.electric400,
        backgroundColor: AppColors.space900,
        onRefresh: _loadAll,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 32),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 820),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // WELCOME HERO CARD
                  GlassPanel(
                    padding: const EdgeInsets.all(18),
                    borderRadius: 22,
                    glowColor: AppColors.electric600,
                    borderColor: AppColors.electric400.withValues(alpha: 0.30),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    AppColors.electric500,
                                    AppColors.electric800,
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(15),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.electric600
                                        .withValues(alpha: 0.4),
                                    blurRadius: 14,
                                  ),
                                ],
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                user?.initials ?? 'U',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            const SizedBox(width: 13),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 4,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      const Text(
                                        'CANDIDATE HUB',
                                        style: TextStyle(
                                          color: AppColors.electric400,
                                          fontSize: 10,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: 1.2,
                                        ),
                                      ),
                                      GestureDetector(
                                        onTap: () => Navigator.of(context)
                                            .pushNamed('/pricing'),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 7,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColors.electric600
                                                .withValues(alpha: 0.18),
                                            borderRadius:
                                                BorderRadius.circular(999),
                                            border: Border.all(
                                              color: AppColors.electric400
                                                  .withValues(alpha: 0.4),
                                            ),
                                          ),
                                          child: Text(
                                            '${(user?.planLabel ?? 'Free').toUpperCase()} PLAN',
                                            style: const TextStyle(
                                              color: AppColors.electric400,
                                              fontSize: 9,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    user?.name ?? 'Candidate',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 21,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -0.4,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'Build ATS resumes, craft tailored cover letters, match live jobs, and track your career momentum.',
                          style: TextStyle(
                            color: AppColors.slate300,
                            fontSize: 13,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: SecondaryGlassBtn(
                                icon: LucideIcons.fileSearch,
                                label: 'Analyze Resume',
                                height: 48,
                                fullWidth: true,
                                onPressed: _handleAnalyzeResume,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Btn3D(
                                height: 48,
                                fullWidth: true,
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 12),
                                onPressed: _handleNewResume,
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(LucideIcons.plus, size: 16),
                                    SizedBox(width: 6),
                                    Flexible(
                                      child: Text(
                                        'New Resume',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(fontSize: 13.5),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // TOP 4 KPI CARDS (2x2 on mobile, 4-col on tablet)
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final isWide = constraints.maxWidth >= 600;
                      final kpis = [
                        _MetricCard(
                          icon: LucideIcons.files,
                          label: 'Active Resumes',
                          value: '${_resumes.length}',
                          accent: AppColors.electric400,
                        ),
                        _MetricCard(
                          icon: LucideIcons.feather,
                          label: 'Cover Letters',
                          value: '${_coverLetters.length}',
                          accent: AppColors.electric400,
                        ),
                        _MetricCard(
                          icon: LucideIcons.bookmarkCheck,
                          label: 'Saved Live Jobs',
                          value: '${_savedJobs.length}',
                          accent: AppColors.electric400,
                        ),
                        _MetricCard(
                          icon: LucideIcons.gauge,
                          label: 'Avg ATS Score',
                          value: _analyses.isEmpty ? '—' : '$_averageScore/100',
                          accent: _analyses.isEmpty
                              ? AppColors.slate400
                              : _scoreColor(_averageScore),
                        ),
                      ];

                      if (isWide) {
                        return Row(
                          children: [
                            for (int i = 0; i < kpis.length; i++) ...[
                              if (i > 0) const SizedBox(width: 10),
                              Expanded(child: kpis[i]),
                            ],
                          ],
                        );
                      }
                      return Column(
                        children: [
                          Row(
                            children: [
                              Expanded(child: kpis[0]),
                              const SizedBox(width: 10),
                              Expanded(child: kpis[1]),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(child: kpis[2]),
                              const SizedBox(width: 10),
                              Expanded(child: kpis[3]),
                            ],
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 14),

                  // WEEKLY QUOTA SUMMARY CARD (4 QUOTAS)
                  GlassPanel(
                    fillColor: AppColors.space850,
                    padding: const EdgeInsets.all(16),
                    borderRadius: 18,
                    borderColor: quota.isAnyLimitReached
                        ? AppColors.amber500.withValues(alpha: 0.45)
                        : AppColors.electric500.withValues(alpha: 0.25),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Expanded(
                              child: Text(
                                'Weekly Quota Summary',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            Text(
                              resetDateLabel,
                              style: const TextStyle(
                                color: AppColors.slate400,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: _QuotaBarItem(
                                icon: LucideIcons.fileEdit,
                                title: 'Resume Builds',
                                remainingLabel:
                                    '${quota.resumesRemaining} / ${quota.resumesLimit} left',
                                ratio: resumeLeftRatio,
                                depleted: quota.isResumeLimitReached,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: _QuotaBarItem(
                                icon: LucideIcons.fileSearch,
                                title: 'ATS Analyses',
                                remainingLabel:
                                    '${quota.analysesRemaining} / ${quota.analysesLimit} left',
                                ratio: analysisLeftRatio,
                                depleted: quota.isAnalysisLimitReached,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: _QuotaBarItem(
                                icon: LucideIcons.feather,
                                title: 'Cover Letters',
                                remainingLabel:
                                    '${quota.coverLettersRemaining} / ${quota.coverLettersLimit} left',
                                ratio: coverLeftRatio,
                                depleted: quota.isCoverLetterLimitReached,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: _QuotaBarItem(
                                icon: LucideIcons.search,
                                title: 'Job Searches',
                                remainingLabel:
                                    '${quota.jobSearchesRemaining} / ${quota.jobSearchesLimit} left',
                                ratio: jobSearchLeftRatio,
                                depleted: quota.isJobSearchLimitReached,
                              ),
                            ),
                          ],
                        ),
                        if (quota.isAnyLimitReached) ...[
                          const SizedBox(height: 12),
                          LiveCountdownPill(
                            resetAtIso: quota.resetAt,
                            prefix: 'Resets in:',
                            onExpired: _loadAll,
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),

                  // 4 CORE PLATFORM MODULE CARDS
                  const Text(
                    'AI Career Suite',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 17.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 10),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final twoCols = constraints.maxWidth >= 480;
                      final cards = [
                        _CoreModuleCard(
                          icon: LucideIcons.fileSearch,
                          title: 'AI Resume Analyzer',
                          description:
                              '100-point ATS scoring, keyword gaps, and rewrite upgrades.',
                          ctaLabel: 'Open Analyzer',
                          onTap: _handleAnalyzeResume,
                        ),
                        _CoreModuleCard(
                          icon: LucideIcons.layoutTemplate,
                          title: '5-Template Resume Builder',
                          description:
                              'Import PDF/DOCX via AI, customize shades, and export A4 PDF.',
                          ctaLabel: 'Open Builder',
                          onTap: _handleNewResume,
                        ),
                        _CoreModuleCard(
                          icon: LucideIcons.feather,
                          title: 'AI Cover Letter Studio',
                          description:
                              'Generate tailored letters across 3 A4 templates & 4 tones.',
                          ctaLabel: 'Open Studio',
                          onTap: () => Navigator.of(context)
                              .pushNamed('/cover-letter')
                              .then((_) => _loadAll()),
                        ),
                        _CoreModuleCard(
                          icon: LucideIcons.briefcase,
                          title: 'Live Job Discovery & Match',
                          description:
                              'Search live jobs, score 6 match criteria, and tailor resumes.',
                          ctaLabel: 'Find Live Jobs',
                          onTap: () => Navigator.of(context)
                              .pushNamed('/jobs')
                              .then((_) => _loadAll()),
                        ),
                      ];

                      if (twoCols) {
                        return Column(
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(child: cards[0]),
                                const SizedBox(width: 10),
                                Expanded(child: cards[1]),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(child: cards[2]),
                                const SizedBox(width: 10),
                                Expanded(child: cards[3]),
                              ],
                            ),
                          ],
                        );
                      }
                      return Column(
                        children: [
                          for (int i = 0; i < cards.length; i++) ...[
                            if (i > 0) const SizedBox(height: 10),
                            cards[i],
                          ],
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 16),

                  if (_error != null) ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(13),
                      margin: const EdgeInsets.only(bottom: 14),
                      decoration: BoxDecoration(
                        color: AppColors.rose500.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: AppColors.rose500.withValues(alpha: 0.42),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            LucideIcons.alertCircle,
                            size: 16,
                            color: AppColors.rose400,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _error!,
                              style: const TextStyle(
                                color: AppColors.rose400,
                                fontSize: 12.8,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  // My Saved Resumes Section
                  _SectionBar(
                    title: 'My Saved Resumes',
                    actionLabel: 'View All',
                    onAction: () => Navigator.of(context)
                        .pushNamed('/resumes')
                        .then((_) => _loadAll()),
                  ),
                  const SizedBox(height: 10),
                  if (_loading)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(28),
                        child: ResumindLoader(
                          size: 52,
                          label: 'Syncing your workspace...',
                        ),
                      ),
                    )
                  else if (_resumes.isEmpty)
                    AppEmptyStateCard(
                      icon: LucideIcons.filePlus2,
                      title: 'No resumes saved yet',
                      subtitle:
                          'Launch the A4 Resume Builder to create your first recruiter-ready resume.',
                      actionLabel: '+ Create Your First Resume',
                      onAction: _handleNewResume,
                    )
                  else
                    ..._resumes.take(4).map((r) {
                      final color = parseHexColor(r.accentColor);
                      final exporting = _exportingId == r.id;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: GlassPanel(
                          fillColor: AppColors.space850,
                          padding: EdgeInsets.zero,
                          borderRadius: 17,
                          child: IntrinsicHeight(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Container(width: 4.5, color: color),
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.all(14),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                r.title,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontWeight: FontWeight.w700,
                                                  fontSize: 15,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 8,
                                                vertical: 3,
                                              ),
                                              decoration: BoxDecoration(
                                                color: color.withValues(
                                                  alpha: 0.18,
                                                ),
                                                borderRadius:
                                                    BorderRadius.circular(999),
                                                border: Border.all(
                                                  color: color.withValues(
                                                    alpha: 0.45,
                                                  ),
                                                ),
                                              ),
                                              child: Text(
                                                r.selectedTemplate
                                                    .toUpperCase(),
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 9.8,
                                                  fontWeight: FontWeight.w800,
                                                  letterSpacing: 0.5,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        if (r.targetRole.trim().isNotEmpty) ...[
                                          const SizedBox(height: 4),
                                          Text(
                                            r.targetRole,
                                            style: const TextStyle(
                                              color: AppColors.slate300,
                                              fontSize: 12.5,
                                            ),
                                          ),
                                        ],
                                        const SizedBox(height: 4),
                                        Text(
                                          'Updated ${_formatDate(r.updatedAt ?? r.createdAt)}',
                                          style: const TextStyle(
                                            color: AppColors.slate400,
                                            fontSize: 11.4,
                                          ),
                                        ),
                                        const SizedBox(height: 12),
                                        Row(
                                          children: [
                                            Expanded(
                                              child: AppCardActionButton(
                                                icon: LucideIcons.download,
                                                label: 'PDF',
                                                isLoading: exporting,
                                                onPressed: () =>
                                                    _exportResumePdf(r),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: AppCardActionButton(
                                                icon: LucideIcons.pencil,
                                                label: 'Edit',
                                                primary: true,
                                                onPressed: () {
                                                  Navigator.of(context)
                                                      .push(
                                                        MaterialPageRoute(
                                                          builder: (_) =>
                                                              BuilderScreen(
                                                            resumeId: r.id,
                                                          ),
                                                        ),
                                                      )
                                                      .then((_) => _loadAll());
                                                },
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            AppSquareIconButton(
                                              icon: LucideIcons.trash2,
                                              color: AppColors.rose400,
                                              onPressed: () =>
                                                  _confirmDeleteResume(r),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }),

                  const SizedBox(height: 22),

                  // Recent Resume Analyses Section
                  _SectionBar(
                    title: 'Recent Resume Analyses',
                    actionLabel: 'View All',
                    onAction: () => Navigator.of(context)
                        .pushNamed('/analyses')
                        .then((_) => _loadAll()),
                  ),
                  const SizedBox(height: 10),
                  if (!_loading && _analyses.isEmpty)
                    AppEmptyStateCard(
                      icon: LucideIcons.fileSearch,
                      title: 'No ATS evaluations yet',
                      subtitle:
                          'Upload your resume to get a 100-point rubric breakdown & bullet upgrades.',
                      actionLabel: 'Run First AI Analysis',
                      onAction: _handleAnalyzeResume,
                      accentColor: AppColors.cyan400,
                    )
                  else
                    ..._analyses.take(4).map((a) {
                      final color = _scoreColor(a.overallScore);
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: GlassPanel(
                          fillColor: AppColors.space850,
                          padding: const EdgeInsets.all(14),
                          borderRadius: 17,
                          child: Row(
                            children: [
                              Container(
                                width: 54,
                                height: 54,
                                decoration: BoxDecoration(
                                  gradient: RadialGradient(
                                    colors: [
                                      color.withValues(alpha: 0.22),
                                      color.withValues(alpha: 0.08),
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(15),
                                  border: Border.all(
                                    color: color.withValues(alpha: 0.55),
                                    width: 1.4,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: color.withValues(alpha: 0.2),
                                      blurRadius: 12,
                                    ),
                                  ],
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      '${a.overallScore}',
                                      style: TextStyle(
                                        color: color,
                                        fontSize: 18,
                                        fontWeight: FontWeight.w800,
                                        height: 1.0,
                                      ),
                                    ),
                                    Text(
                                      'ATS',
                                      style: TextStyle(
                                        color: color.withValues(alpha: 0.85),
                                        fontSize: 8.5,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 0.8,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      a.resumeTitle,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 14,
                                      ),
                                    ),
                                    if (a.targetRole.trim().isNotEmpty)
                                      Text(
                                        a.targetRole,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: AppColors.slate300,
                                          fontSize: 12,
                                        ),
                                      ),
                                    Text(
                                      _formatDate(a.createdAt),
                                      style: const TextStyle(
                                        color: AppColors.slate400,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              TextButton(
                                onPressed: a.id == null
                                    ? null
                                    : () {
                                        Navigator.of(context).push(
                                          MaterialPageRoute(
                                            builder: (_) =>
                                                AnalysisResultsScreen(
                                              analysisId: a.id,
                                            ),
                                          ),
                                        );
                                      },
                                style: TextButton.styleFrom(
                                  backgroundColor: AppColors.electric600
                                      .withValues(alpha: 0.18),
                                  foregroundColor: AppColors.electric400,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 8,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                    side: BorderSide(
                                      color: AppColors.electric400
                                          .withValues(alpha: 0.25),
                                    ),
                                  ),
                                ),
                                child: const Text(
                                  'View Breakdown',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),

                  const SizedBox(height: 24),

                  // A4 Resume Template Gallery
                  const Text(
                    'A4 Resume Template Gallery',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Preview all 5 recruiter-tested layouts with live custom accent shades.',
                    style: TextStyle(color: AppColors.slate400, fontSize: 12.5),
                  ),
                  const SizedBox(height: 12),
                  GlassPanel(
                    padding: const EdgeInsets.all(14),
                    glowColor: parseHexColor(_galleryColor),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: TemplateSelectorRow(
                                selectedTemplate: _galleryTemplate,
                                onSelected: (t) =>
                                    setState(() => _galleryTemplate = t),
                              ),
                            ),
                            const SizedBox(width: 8),
                            ColorPickerTriggerButton(
                              currentHex: _galleryColor,
                              onColorSelected: (hex) =>
                                  setState(() => _galleryColor = hex),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        A4ResumeViewport(data: demoPreview),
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

class _CoreModuleCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;
  final String ctaLabel;
  final VoidCallback onTap;

  const _CoreModuleCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.ctaLabel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: GlassPanel(
        fillColor: AppColors.space850,
        padding: const EdgeInsets.all(15),
        borderRadius: 18,
        borderColor: AppColors.electric500.withValues(alpha: 0.22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AppColors.electric600.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(
                      color: AppColors.electric400.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Icon(icon, size: 18, color: AppColors.electric400),
                ),
                const Spacer(),
                const Icon(
                  LucideIcons.chevronRight,
                  size: 16,
                  color: AppColors.electric400,
                ),
              ],
            ),
            const SizedBox(height: 11),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14.5,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              description,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.slate400,
                fontSize: 12,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              ctaLabel,
              style: const TextStyle(
                color: AppColors.electric400,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuotaBarItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final String remainingLabel;
  final double ratio;
  final bool depleted;

  const _QuotaBarItem({
    required this.icon,
    required this.title,
    required this.remainingLabel,
    required this.ratio,
    required this.depleted,
  });

  @override
  Widget build(BuildContext context) {
    final accent = depleted ? AppColors.amber400 : AppColors.electric400;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 13.5, color: accent),
            const SizedBox(width: 5),
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.slate300,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          remainingLabel,
          style: TextStyle(
            color: depleted ? AppColors.amber400 : Colors.white,
            fontSize: 13,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: ratio,
            minHeight: 5,
            backgroundColor: AppColors.space950,
            valueColor: AlwaysStoppedAnimation<Color>(accent),
          ),
        ),
      ],
    );
  }
}

class _MetricCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color accent;

  const _MetricCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return GlassPanel(
      fillColor: AppColors.space850,
      padding: const EdgeInsets.all(13),
      borderRadius: 17,
      glowColor: accent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: accent.withValues(alpha: 0.32)),
            ),
            child: Icon(icon, size: 16, color: accent),
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18.5,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.slate400,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionBar extends StatelessWidget {
  final String title;
  final String actionLabel;
  final VoidCallback onAction;

  const _SectionBar({
    required this.title,
    required this.actionLabel,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 17.5,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
            ),
          ),
        ),
        TextButton(
          onPressed: onAction,
          style: TextButton.styleFrom(
            foregroundColor: AppColors.electric400,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                actionLabel,
                style: const TextStyle(
                  color: AppColors.electric400,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 3),
              const Icon(
                LucideIcons.chevronRight,
                size: 14,
                color: AppColors.electric400,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
