import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../config/app_icons.dart';
import 'package:provider/provider.dart';

import '../config/theme.dart';
import '../models/analysis_model.dart';
import '../providers/auth_provider.dart';
import '../services/api_service.dart';
import '../widgets/glass_panel.dart';
import '../widgets/navbar_drawer.dart';

class AnalysisResultsScreen extends StatefulWidget {
  final AnalysisResult? initialResult;
  final String? analysisId;

  const AnalysisResultsScreen({
    super.key,
    this.initialResult,
    this.analysisId,
  });

  @override
  State<AnalysisResultsScreen> createState() => _AnalysisResultsScreenState();
}

class _AnalysisResultsScreenState extends State<AnalysisResultsScreen>
    with SingleTickerProviderStateMixin {
  AnalysisResult? _result;
  bool _loading = false;
  String? _error;
  String _issueFilter = 'all'; // all, critical, warning, tip

  late final AnimationController _gaugeController;

  @override
  void initState() {
    super.initState();
    _gaugeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
    if (widget.initialResult != null) {
      _result = widget.initialResult;
      _gaugeController.forward();
    } else if (widget.analysisId != null) {
      _fetchById(widget.analysisId!);
    }
  }

  @override
  void dispose() {
    _gaugeController.dispose();
    super.dispose();
  }

  Future<void> _fetchById(String id) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final loaded =
          await context.read<AuthProvider>().apiService.getAnalysisById(id);
      if (!mounted) return;
      setState(() => _result = loaded);
      _gaugeController.forward(from: 0);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'Unable to load this analysis report.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Color _scoreColor(int score) {
    if (score >= 80) return AppColors.emerald400;
    if (score >= 60) return AppColors.electric400;
    return AppColors.amber400;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.space950,
      appBar: const ResumindAppBar(currentRoute: '/analysis-results', showBackButton: true),
      endDrawer: const ResumindDrawer(currentRoute: '/analyses'),
      body: _loading
          ? const Center(
              child: ResumindLoader(
                size: 58,
                label: 'Loading ATS breakdown...',
              ),
            )
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: GlassPanel(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(LucideIcons.alertCircle, color: AppColors.rose400, size: 32),
                          const SizedBox(height: 10),
                          Text(
                            _error!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: Colors.white),
                          ),
                          const SizedBox(height: 14),
                          Btn3D(
                            onPressed: () => Navigator.of(context).pop(),
                            child: const Text('Go Back'),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              : _result == null
                  ? const Center(
                      child: Text(
                        'No analysis report available.',
                        style: TextStyle(color: AppColors.slate400),
                      ),
                    )
                  : _buildReport(_result!),
    );
  }

  Widget _buildReport(AnalysisResult report) {
    final scoreColor = _scoreColor(report.overallScore);
    final filteredIssues = report.issues.where((issue) {
      if (_issueFilter == 'all') return true;
      return issue.normalizedSeverity == _issueFilter;
    }).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 40),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Title Header
              Text(
                report.resumeTitle,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (report.targetRole.trim().isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  'Target Role: ${report.targetRole}',
                  style: const TextStyle(
                    color: AppColors.electric400,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              const SizedBox(height: 16),

              // 3D Hero Radial Score Gauge Card
              GlassPanel(
                padding: const EdgeInsets.all(20),
                borderColor: scoreColor.withValues(alpha: 0.35),
                child: Column(
                  children: [
                    AnimatedBuilder(
                      animation: _gaugeController,
                      builder: (context, _) {
                        final animatedVal = report.overallScore * _gaugeController.value;
                        return SizedBox(
                          width: 170,
                          height: 170,
                          child: CustomPaint(
                            painter: _RadialScoreGaugePainter(
                              progress: (animatedVal / 100.0).clamp(0.0, 1.0),
                              color: scoreColor,
                            ),
                            child: Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    '${animatedVal.round()}',
                                    style: TextStyle(
                                      color: scoreColor,
                                      fontSize: 44,
                                      fontWeight: FontWeight.w900,
                                      height: 1.0,
                                    ),
                                  ),
                                  const Text(
                                    '/ 100 pts',
                                    style: TextStyle(
                                      color: AppColors.slate400,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                      decoration: BoxDecoration(
                        color: scoreColor.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: scoreColor.withValues(alpha: 0.5)),
                      ),
                      child: Text(
                        report.gradeLabel,
                        style: TextStyle(
                          color: scoreColor,
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        _SummaryCountPill(
                          count: report.strengths.length,
                          label: 'Key Strengths',
                          color: AppColors.emerald400,
                        ),
                        const SizedBox(width: 8),
                        _SummaryCountPill(
                          count: report.issues.length,
                          label: 'Action Items',
                          color: AppColors.amber400,
                        ),
                        const SizedBox(width: 8),
                        _SummaryCountPill(
                          count: report.rewriteSuggestions.length,
                          label: 'Bullet Rewrites',
                          color: AppColors.electric400,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // 6-Category Rubric Breakdown
              const _ReportSectionTitle(
                icon: LucideIcons.barChart3,
                title: '6-Category Rubric Breakdown',
              ),
              const SizedBox(height: 10),
              ...report.scoreBreakdown.entries.map((entry) {
                final cat = entry.category;
                final pctColor = cat.ratio >= 0.8
                    ? AppColors.emerald400
                    : cat.ratio >= 0.6
                        ? AppColors.electric400
                        : AppColors.amber400;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: GlassPanel(
                    fillColor: AppColors.space850,
                    padding: const EdgeInsets.all(15),
                    borderRadius: 16,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                entry.label,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                              decoration: BoxDecoration(
                                color: pctColor.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                '${cat.score} / ${cat.max}',
                                style: TextStyle(
                                  color: pctColor,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: LinearProgressIndicator(
                            value: cat.ratio,
                            minHeight: 7,
                            backgroundColor: AppColors.space800,
                            valueColor: AlwaysStoppedAnimation<Color>(pctColor),
                          ),
                        ),
                        if (cat.explanation.trim().isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text(
                            cat.explanation,
                            style: const TextStyle(
                              color: AppColors.slate300,
                              fontSize: 12.5,
                              height: 1.45,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              }),

              // Verified Resume Strengths
              if (report.strengths.isNotEmpty) ...[
                const SizedBox(height: 18),
                const _ReportSectionTitle(
                  icon: LucideIcons.checkCircle2,
                  title: 'Verified Resume Strengths',
                  color: AppColors.emerald400,
                ),
                const SizedBox(height: 10),
                ...report.strengths.map(
                  (s) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: GlassPanel(
                      fillColor: AppColors.space850,
                      borderColor: AppColors.emerald500.withValues(alpha: 0.28),
                      padding: const EdgeInsets.all(15),
                      borderRadius: 16,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.title,
                            style: const TextStyle(
                              color: AppColors.emerald400,
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                          if (s.evidence.trim().isNotEmpty) ...[
                            const SizedBox(height: 6),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(10),
                                decoration: const BoxDecoration(
                                  color: AppColors.space900,
                                  border: Border(
                                    left: BorderSide(color: AppColors.emerald400, width: 3),
                                  ),
                                ),
                                child: Text(
                                  '"${s.evidence}"',
                                  style: const TextStyle(
                                    color: AppColors.slate200,
                                    fontSize: 12.4,
                                    fontStyle: FontStyle.italic,
                                    height: 1.45,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ],

              // Prioritized Improvements
              if (report.issues.isNotEmpty) ...[
                const SizedBox(height: 18),
                const _ReportSectionTitle(
                  icon: LucideIcons.alertTriangle,
                  title: 'Prioritized Improvements',
                  color: AppColors.amber400,
                ),
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _FilterPill(
                        label: 'All (${report.issues.length})',
                        active: _issueFilter == 'all',
                        onTap: () => setState(() => _issueFilter = 'all'),
                      ),
                      _FilterPill(
                        label: 'Critical',
                        active: _issueFilter == 'critical',
                        color: AppColors.rose400,
                        onTap: () => setState(() => _issueFilter = 'critical'),
                      ),
                      _FilterPill(
                        label: 'Warning',
                        active: _issueFilter == 'warning',
                        color: AppColors.amber400,
                        onTap: () => setState(() => _issueFilter = 'warning'),
                      ),
                      _FilterPill(
                        label: 'Tip',
                        active: _issueFilter == 'tip',
                        color: AppColors.electric400,
                        onTap: () => setState(() => _issueFilter = 'tip'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                ...filteredIssues.map((issue) {
                  final sev = issue.normalizedSeverity;
                  final sevColor = sev == 'critical'
                      ? AppColors.rose400
                      : sev == 'warning'
                          ? AppColors.amber400
                          : AppColors.electric400;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: GlassPanel(
                      fillColor: AppColors.space850,
                      borderColor: sevColor.withValues(alpha: 0.32),
                      padding: const EdgeInsets.all(15),
                      borderRadius: 16,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: sevColor.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  sev.toUpperCase(),
                                  style: TextStyle(
                                    color: sevColor,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                issue.section,
                                style: const TextStyle(
                                  color: AppColors.slate400,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            issue.issue,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 13.8,
                            ),
                          ),
                          if (issue.recommendation.trim().isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: AppColors.space900,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: AppColors.electric500.withValues(alpha: 0.2),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'ACTIONABLE FIX',
                                    style: TextStyle(
                                      color: AppColors.electric400,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.8,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    issue.recommendation,
                                    style: const TextStyle(
                                      color: AppColors.slate200,
                                      fontSize: 12.5,
                                      height: 1.45,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                }),
              ],

              // Missing Job Description Keywords
              if (report.keywordGaps.isNotEmpty) ...[
                const SizedBox(height: 18),
                const _ReportSectionTitle(
                  icon: LucideIcons.keyRound,
                  title: 'Missing Job Description Keywords',
                  color: AppColors.electric400,
                ),
                const SizedBox(height: 10),
                ...report.keywordGaps.map(
                  (gap) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: GlassPanel(
                      fillColor: AppColors.space850,
                      padding: const EdgeInsets.all(14),
                      borderRadius: 15,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppColors.electric600.withValues(alpha: 0.22),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: AppColors.electric400.withValues(alpha: 0.45),
                              ),
                            ),
                            child: Text(
                              '+ ${gap.keyword}',
                              style: const TextStyle(
                                color: AppColors.electric400,
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          if (gap.context.trim().isNotEmpty) ...[
                            const SizedBox(height: 7),
                            Text(
                              gap.context,
                              style: const TextStyle(color: AppColors.slate300, fontSize: 12.3),
                            ),
                          ],
                          if (gap.recommendation.trim().isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              gap.recommendation,
                              style: const TextStyle(
                                color: AppColors.slate200,
                                fontSize: 12.4,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ],

              // AI Bullet Point Upgrades (Before & After)
              if (report.rewriteSuggestions.isNotEmpty) ...[
                const SizedBox(height: 18),
                const _ReportSectionTitle(
                  icon: LucideIcons.sparkles,
                  title: 'AI Bullet Point Upgrades (Before & After)',
                  color: AppColors.emerald400,
                ),
                const SizedBox(height: 10),
                ...report.rewriteSuggestions.map(
                  (rw) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: GlassPanel(
                      fillColor: AppColors.space850,
                      padding: const EdgeInsets.all(15),
                      borderRadius: 16,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                rw.section.toUpperCase(),
                                style: const TextStyle(
                                  color: AppColors.electric400,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.8,
                                ),
                              ),
                              const Spacer(),
                              InkWell(
                                onTap: () {
                                  Clipboard.setData(ClipboardData(text: rw.suggested));
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text('Upgraded bullet copied!')),
                                  );
                                },
                                borderRadius: BorderRadius.circular(8),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                  decoration: BoxDecoration(
                                    color: AppColors.emerald500.withValues(alpha: 0.16),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: AppColors.emerald400.withValues(alpha: 0.4),
                                    ),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(LucideIcons.copy, size: 12, color: AppColors.emerald400),
                                      SizedBox(width: 5),
                                      Text(
                                        'Copy',
                                        style: TextStyle(
                                          color: AppColors.emerald400,
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(11),
                            decoration: BoxDecoration(
                              color: AppColors.rose500.withValues(alpha: 0.10),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: AppColors.rose500.withValues(alpha: 0.3)),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'ORIGINAL PHRASING',
                                  style: TextStyle(
                                    color: AppColors.rose400,
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.7,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  rw.original,
                                  style: const TextStyle(
                                    color: AppColors.slate200,
                                    fontSize: 12.5,
                                    height: 1.45,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(11),
                            decoration: BoxDecoration(
                              color: AppColors.emerald500.withValues(alpha: 0.11),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: AppColors.emerald500.withValues(alpha: 0.35),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'UPGRADED ATS BULLET',
                                  style: TextStyle(
                                    color: AppColors.emerald400,
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.7,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  rw.suggested,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12.8,
                                    fontWeight: FontWeight.w600,
                                    height: 1.45,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (rw.reason.trim().isNotEmpty) ...[
                            const SizedBox(height: 7),
                            Text(
                              'Why it works: ${rw.reason}',
                              style: const TextStyle(
                                color: AppColors.slate400,
                                fontSize: 11.8,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ],

              if (report.disclaimer.trim().isNotEmpty) ...[
                const SizedBox(height: 16),
                Text(
                  report.disclaimer,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.slate500, fontSize: 11.5),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _RadialScoreGaugePainter extends CustomPainter {
  final double progress;
  final Color color;

  const _RadialScoreGaugePainter({
    required this.progress,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width / 2) - 12;

    final trackPaint = Paint()
      ..color = AppColors.space800
      ..strokeWidth = 13
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, trackPaint);

    final glowPaint = Paint()
      ..color = color.withValues(alpha: 0.25)
      ..strokeWidth = 20
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);

    final arcPaint = Paint()
      ..shader = SweepGradient(
        startAngle: -math.pi / 2,
        endAngle: math.pi * 1.5,
        colors: [color.withValues(alpha: 0.7), color],
      ).createShader(Rect.fromCircle(center: center, radius: radius))
      ..strokeWidth = 13
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final sweep = progress * math.pi * 2;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      sweep,
      false,
      glowPaint,
    );
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      sweep,
      false,
      arcPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _RadialScoreGaugePainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}

class _SummaryCountPill extends StatelessWidget {
  final int count;
  final String label;
  final Color color;

  const _SummaryCountPill({
    required this.count,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
        decoration: BoxDecoration(
          color: AppColors.space850,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.28)),
        ),
        child: Column(
          children: [
            Text(
              '$count',
              style: TextStyle(
                color: color,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.slate300,
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReportSectionTitle extends StatelessWidget {
  final IconData icon;
  final String title;
  final Color color;

  const _ReportSectionTitle({
    required this.icon,
    required this.title,
    this.color = AppColors.electric400,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }
}

class _FilterPill extends StatelessWidget {
  final String label;
  final bool active;
  final Color color;
  final VoidCallback onTap;

  const _FilterPill({
    required this.label,
    required this.active,
    this.color = AppColors.electric400,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: active ? color.withValues(alpha: 0.22) : AppColors.space850,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: active ? color : AppColors.electric500.withValues(alpha: 0.2),
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: active ? Colors.white : AppColors.slate300,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}
