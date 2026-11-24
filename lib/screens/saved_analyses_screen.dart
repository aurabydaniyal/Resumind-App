import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../config/app_icons.dart';
import 'package:provider/provider.dart';

import '../config/theme.dart';
import '../models/analysis_model.dart';
import '../providers/auth_provider.dart';
import '../services/api_service.dart';
import '../widgets/glass_panel.dart';
import '../widgets/navbar_drawer.dart';
import '../widgets/weekly_limit_modal.dart';
import 'analysis_results_screen.dart';

class SavedAnalysesScreen extends StatefulWidget {
  const SavedAnalysesScreen({super.key});

  @override
  State<SavedAnalysesScreen> createState() => _SavedAnalysesScreenState();
}

class _SavedAnalysesScreenState extends State<SavedAnalysesScreen> {
  List<AnalysisResult> _analyses = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final auth = context.read<AuthProvider>();
      await auth.refreshUser();
      final list = await auth.apiService.getAnalyses();
      if (!mounted) return;
      setState(() => _analyses = list);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _runNew() {
    final quota = context.read<AuthProvider>().weeklyQuota;
    if (quota.isAnalysisLimitReached) {
      showWeeklyLimitModal(context: context, limitType: 'analysis', quota: quota);
      return;
    }
    Navigator.of(context).pushNamed('/analyzer').then((_) => _load());
  }

  Future<void> _deleteAnalysis(AnalysisResult item) async {
    if (item.id == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.space900,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: AppColors.rose500.withValues(alpha: 0.4)),
        ),
        title: const Text('Delete Report?', style: TextStyle(color: Colors.white)),
        content: Text(
          'Permanently delete the analysis report for "${item.resumeTitle}"?',
          style: const TextStyle(color: AppColors.slate300),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel', style: TextStyle(color: AppColors.slate400)),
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
      await context.read<AuthProvider>().apiService.deleteAnalysis(item.id!);
      if (!mounted) return;
      setState(() => _analyses.removeWhere((a) => a.id == item.id));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Color _scoreColor(int score) {
    if (score >= 80) return AppColors.emerald400;
    if (score >= 60) return AppColors.electric400;
    return AppColors.amber400;
  }

  String _formatDate(String? iso) {
    final dt = iso != null ? DateTime.tryParse(iso) : null;
    if (dt == null) return 'Recently';
    return DateFormat('MMM d, yyyy').format(dt.toLocal());
  }

  @override
  Widget build(BuildContext context) {
    final quota = context.watch<AuthProvider>().weeklyQuota;

    return Scaffold(
      backgroundColor: AppColors.space950,
      appBar: const ResumindAppBar(currentRoute: '/analyses', showBackButton: true),
      endDrawer: const ResumindDrawer(currentRoute: '/analyses'),
      body: RefreshIndicator(
        color: AppColors.electric400,
        backgroundColor: AppColors.space900,
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 36),
          children: [
            GlassPanel(
              fillColor: AppColors.space850,
              padding: const EdgeInsets.all(18),
              borderRadius: 20,
              glowColor: AppColors.cyan400,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: AppColors.cyan400.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(13),
                          border: Border.all(
                            color: AppColors.cyan400.withValues(alpha: 0.35),
                          ),
                        ),
                        child: const Icon(
                          LucideIcons.barChart3,
                          size: 20,
                          color: AppColors.cyan400,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'ATS Analysis History',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 21,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.3,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Review 100-point rubric scores, missing keywords, and AI rewrites.',
                              style: TextStyle(
                                color: AppColors.slate400,
                                fontSize: 12.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Btn3D(
                    fullWidth: true,
                    height: 48,
                    onPressed: _runNew,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(LucideIcons.sparkles, size: 16),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            'Run New Analysis (${quota.analysesRemaining}/${quota.analysesLimit} left)',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(_error!, style: const TextStyle(color: AppColors.rose400)),
              ),

            if (_loading)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(36),
                  child: ResumindLoader(
                    size: 54,
                    label: 'Loading ATS reports...',
                  ),
                ),
              )
            else if (_analyses.isEmpty)
              AppEmptyStateCard(
                icon: LucideIcons.barChart3,
                title: 'No Analysis Reports Yet',
                subtitle:
                    'Upload a resume in the AI Analyzer to generate your first ATS intelligence report.',
                actionLabel: 'Run First Analysis',
                onAction: _runNew,
                accentColor: AppColors.cyan400,
              )
            else
              ..._analyses.map((a) {
                final color = _scoreColor(a.overallScore);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: GlassPanel(
                    fillColor: AppColors.space850,
                    padding: const EdgeInsets.all(16),
                    borderRadius: 18,
                    glowColor: color,
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 56,
                              height: 56,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    color.withValues(alpha: 0.22),
                                    color.withValues(alpha: 0.08),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: color.withValues(alpha: 0.55),
                                  width: 1.2,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: color.withValues(alpha: 0.2),
                                    blurRadius: 12,
                                    offset: const Offset(0, 3),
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
                                      fontSize: 19,
                                      fontWeight: FontWeight.w900,
                                      height: 1.0,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'ATS',
                                    style: TextStyle(
                                      color: color.withValues(alpha: 0.85),
                                      fontSize: 9,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.7,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 13),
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
                                      fontWeight: FontWeight.w800,
                                      fontSize: 15.5,
                                      letterSpacing: -0.2,
                                    ),
                                  ),
                                  if (a.targetRole.trim().isNotEmpty) ...[
                                    const SizedBox(height: 3),
                                    Text(
                                      a.targetRole,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: AppColors.slate300,
                                        fontSize: 12.8,
                                      ),
                                    ),
                                  ],
                                  const SizedBox(height: 3),
                                  Text(
                                    _formatDate(a.createdAt),
                                    style: const TextStyle(
                                      color: AppColors.slate400,
                                      fontSize: 11.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: AppCardActionButton(
                                icon: LucideIcons.barChart3,
                                label: 'View Breakdown',
                                primary: true,
                                onPressed: a.id == null
                                    ? null
                                    : () => Navigator.of(context).push(
                                          MaterialPageRoute(
                                            builder: (_) =>
                                                AnalysisResultsScreen(analysisId: a.id),
                                          ),
                                        ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            AppSquareIconButton(
                              icon: LucideIcons.trash2,
                              color: AppColors.rose400,
                              onPressed: () => _deleteAnalysis(a),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}
