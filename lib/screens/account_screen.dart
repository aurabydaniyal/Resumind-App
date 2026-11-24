import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../config/app_icons.dart';
import 'package:provider/provider.dart';

import '../config/theme.dart';
import '../models/analysis_model.dart';
import '../models/resume_model.dart';
import '../providers/auth_provider.dart';
import '../widgets/glass_panel.dart';
import '../widgets/navbar_drawer.dart';
import '../widgets/weekly_limit_modal.dart';

class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  int _resumeCount = 0;
  int _analysisCount = 0;
  int _topScore = 0;
  bool _loadingStats = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadData());
  }

  Future<void> _loadData() async {
    final auth = context.read<AuthProvider>();
    setState(() => _loadingStats = true);
    try {
      await auth.refreshUser();
      final results = await Future.wait([
        auth.apiService.getResumes(),
        auth.apiService.getAnalyses(),
      ]);
      final resumes = results[0] as List<ResumeModel>;
      final analyses = results[1] as List<AnalysisResult>;
      int best = 0;
      for (final a in analyses) {
        if (a.overallScore > best) best = a.overallScore;
      }
      if (!mounted) return;
      setState(() {
        _resumeCount = resumes.length;
        _analysisCount = analyses.length;
        _topScore = best;
      });
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loadingStats = false);
    }
  }

  Future<void> _signOut() async {
    final nav = Navigator.of(context);
    await context.read<AuthProvider>().logout();
    nav.pushNamedAndRemoveUntil('/', (r) => false);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.user;
    final quota = auth.weeklyQuota;

    final memberSince = user?.createdAt != null && DateTime.tryParse(user!.createdAt!) != null
        ? DateFormat('MMMM yyyy').format(DateTime.parse(user.createdAt!).toLocal())
        : 'Active Member';

    final resumeProgress = quota.resumesLimit > 0
        ? (quota.resumesUsed / quota.resumesLimit).clamp(0.0, 1.0)
        : 0.0;
    final analysisProgress = quota.analysesLimit > 0
        ? (quota.analysesUsed / quota.analysesLimit).clamp(0.0, 1.0)
        : 0.0;

    return Scaffold(
      backgroundColor: AppColors.space950,
      appBar: const ResumindAppBar(currentRoute: '/account', showBackButton: true),
      endDrawer: const ResumindDrawer(currentRoute: '/account'),
      body: RefreshIndicator(
        color: AppColors.electric400,
        backgroundColor: AppColors.space900,
        onRefresh: _loadData,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 40),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 740),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 3D Profile Banner
                  GlassPanel(
                    padding: const EdgeInsets.all(20),
                    borderColor: Colors.white.withValues(alpha: 0.12),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 60,
                              height: 60,
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [AppColors.electric500, AppColors.electric700],
                                ),
                                borderRadius: BorderRadius.circular(18),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.electric600.withValues(alpha: 0.4),
                                    blurRadius: 16,
                                  ),
                                ],
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                user?.initials ?? 'U',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: AppColors.space950,
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(
                                        color: Colors.white.withValues(alpha: 0.16),
                                      ),
                                    ),
                                    child: const Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(LucideIcons.badgeCheck, size: 12, color: AppColors.electric400),
                                        SizedBox(width: 4),
                                        Text(
                                          'Verified Candidate Profile',
                                          style: TextStyle(
                                            color: AppColors.electric400,
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    user?.name ?? 'Candidate',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 19,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  Text(
                                    user?.email ?? '',
                                    style: const TextStyle(
                                      color: AppColors.slate400,
                                      fontSize: 12.8,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        SecondaryGlassBtn(
                          icon: LucideIcons.logOut,
                          label: 'Sign Out',
                          height: 46,
                          fullWidth: true,
                          accentColor: AppColors.rose400,
                          onPressed: _signOut,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Career Activity Snapshot
                  const Text(
                    'Career Activity Snapshot',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _SnapshotStat(
                          label: 'Saved Resumes',
                          value: _loadingStats ? '…' : '$_resumeCount',
                          icon: LucideIcons.files,
                          color: AppColors.electric400,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _SnapshotStat(
                          label: 'Top ATS Score',
                          value: _loadingStats
                              ? '…'
                              : (_analysisCount == 0 ? '—' : '$_topScore'),
                          icon: LucideIcons.trophy,
                          color: AppColors.electric400,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _SnapshotStat(
                          label: 'ATS Reviews Run',
                          value: _loadingStats ? '…' : '$_analysisCount',
                          icon: LucideIcons.fileSearch,
                          color: AppColors.electric400,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Weekly Usage Limit Left Card
                  GlassPanel(
                    fillColor: AppColors.space850,
                    padding: const EdgeInsets.all(18),
                    borderColor: quota.isAnyLimitReached
                        ? AppColors.amber500.withValues(alpha: 0.45)
                        : Colors.white.withValues(alpha: 0.12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Expanded(
                              child: Text(
                                'Weekly Usage Limit Left',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            // Conditional Timer Rule:
                            // Show emerald Active badge (NO timer) when both limits > 0
                            if (!quota.isAnyLimitReached)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                decoration: BoxDecoration(
                                  color: AppColors.electric600.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: AppColors.electric500.withValues(alpha: 0.45),
                                  ),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(LucideIcons.checkCircle2, size: 12, color: AppColors.electric400),
                                    SizedBox(width: 5),
                                    Text(
                                      'Weekly Quota Active',
                                      style: TextStyle(
                                        color: AppColors.electric400,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                        // Show live 1-second countdown ONLY when either limit is 0
                        if (quota.isAnyLimitReached) ...[
                          const SizedBox(height: 10),
                          LiveCountdownPill(
                            resetAtIso: quota.resetAt,
                            prefix: 'Limit resets in:',
                            onExpired: _loadData,
                          ),
                        ],
                        const SizedBox(height: 16),

                        // Resume Builds Progress
                        _QuotaProgressBlock(
                          title: 'Weekly Resume Builds',
                          leftLabel: '${quota.resumesRemaining} / ${quota.resumesLimit} Left',
                          usedText: 'Used this week: ${quota.resumesUsed}',
                          remainingText: 'Remaining: ${quota.resumesRemaining} builds left',
                          progress: resumeProgress,
                          depleted: quota.isResumeLimitReached,
                        ),
                        const SizedBox(height: 16),

                        // AI ATS Analyses Progress
                        _QuotaProgressBlock(
                          title: 'Weekly AI ATS Analyses',
                          leftLabel: '${quota.analysesRemaining} / ${quota.analysesLimit} Left',
                          usedText: 'Used this week: ${quota.analysesUsed}',
                          remainingText: 'Remaining: ${quota.analysesRemaining} analyses left',
                          progress: analysisProgress,
                          depleted: quota.isAnalysisLimitReached,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Personal Details (Zero Technical/DB Details!)
                  GlassPanel(
                    fillColor: AppColors.space850,
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Personal Details',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 12),
                        _DetailRow(label: 'Full Name', value: user?.name ?? '—'),
                        const Divider(height: 20),
                        _DetailRow(label: 'Registered Email', value: user?.email ?? '—'),
                        const Divider(height: 20),
                        _DetailRow(
                          label: 'Membership Status',
                          value: 'Free Standard Plan ($memberSince)',
                          valueColor: AppColors.electric400,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Career Workspace Quick Links
                  GlassPanel(
                    fillColor: AppColors.space850,
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Career Workspace Quick Links',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 10),
                        _QuickLinkTile(
                          icon: LucideIcons.layoutDashboard,
                          title: 'Candidate Hub',
                          subtitle: 'Dashboard overview & template gallery',
                          onTap: () => Navigator.of(context).pushNamed('/dashboard'),
                        ),
                        _QuickLinkTile(
                          icon: LucideIcons.fileEdit,
                          title: 'Resume Builder Studio',
                          subtitle: 'Edit resumes or export vector A4 PDFs',
                          onTap: () => Navigator.of(context).pushNamed('/builder'),
                        ),
                        _QuickLinkTile(
                          icon: LucideIcons.fileSearch,
                          title: 'AI Resume Analyzer',
                          subtitle: 'Run a 100-point ATS intelligence evaluation',
                          onTap: () => Navigator.of(context).pushNamed('/analyzer'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Privacy & Data Guarantees
                  GlassPanel(
                    fillColor: AppColors.space900,
                    borderColor: Colors.white.withValues(alpha: 0.12),
                    padding: const EdgeInsets.all(18),
                    child: const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(LucideIcons.shieldCheck, size: 18, color: AppColors.electric400),
                            SizedBox(width: 8),
                            Text(
                              'Privacy & Data Guarantees',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 15.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 10),
                        _GuaranteeRow('Uploaded PDF, DOCX, and TXT files are extracted directly on your device.'),
                        _GuaranteeRow('Strict Truthfulness Protocol: zero fabricated experience or metrics.'),
                        _GuaranteeRow('Delete any saved resume or ATS analysis report anytime with one tap.'),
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

class _SnapshotStat extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _SnapshotStat({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return GlassPanel(
      fillColor: AppColors.space850,
      padding: const EdgeInsets.all(13),
      borderRadius: 16,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 17, color: color),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 19,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: AppColors.slate400, fontSize: 11),
          ),
        ],
      ),
    );
  }
}

class _QuotaProgressBlock extends StatelessWidget {
  final String title;
  final String leftLabel;
  final String usedText;
  final String remainingText;
  final double progress;
  final bool depleted;

  const _QuotaProgressBlock({
    required this.title,
    required this.leftLabel,
    required this.usedText,
    required this.remainingText,
    required this.progress,
    required this.depleted,
  });

  @override
  Widget build(BuildContext context) {
    final barColor = depleted ? AppColors.amber400 : AppColors.electric400;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13.8,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Text(
              leftLabel,
              style: TextStyle(
                color: depleted ? AppColors.amber400 : AppColors.electric400,
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 8,
            backgroundColor: AppColors.space800,
            valueColor: AlwaysStoppedAnimation<Color>(barColor),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(usedText, style: const TextStyle(color: AppColors.slate400, fontSize: 11.5)),
            Text(
              remainingText,
              style: TextStyle(
                color: depleted ? AppColors.amber400 : AppColors.slate300,
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _DetailRow({
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(label, style: const TextStyle(color: AppColors.slate400, fontSize: 13)),
        const Spacer(),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: TextStyle(
              color: valueColor ?? Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _QuickLinkTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _QuickLinkTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: AppColors.space950,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: AppColors.electric500.withValues(alpha: 0.4),
          ),
        ),
        child: Icon(icon, size: 18, color: AppColors.electric400),
      ),
      title: Text(
        title,
        style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700),
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(color: AppColors.slate400, fontSize: 12),
      ),
      trailing: const Icon(LucideIcons.chevronRight, size: 16, color: AppColors.slate400),
      onTap: onTap,
    );
  }
}

class _GuaranteeRow extends StatelessWidget {
  final String text;
  const _GuaranteeRow(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 2),
            child: Icon(LucideIcons.check, size: 14, color: AppColors.electric400),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(color: AppColors.slate300, fontSize: 12.5, height: 1.45),
            ),
          ),
        ],
      ),
    );
  }
}
