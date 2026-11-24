import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../config/app_icons.dart';
import 'package:provider/provider.dart';

import '../config/theme.dart';
import '../models/resume_model.dart';
import '../providers/auth_provider.dart';
import '../services/api_service.dart';
import '../services/pdf_generator_service.dart';
import '../widgets/glass_panel.dart';
import '../widgets/navbar_drawer.dart';
import '../widgets/weekly_limit_modal.dart';
import 'builder_screen.dart';

class SavedResumesScreen extends StatefulWidget {
  const SavedResumesScreen({super.key});

  @override
  State<SavedResumesScreen> createState() => _SavedResumesScreenState();
}

class _SavedResumesScreenState extends State<SavedResumesScreen> {
  List<ResumeModel> _resumes = [];
  bool _loading = true;
  String? _error;
  String? _exportingId;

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
      final list = await auth.apiService.getResumes();
      if (!mounted) return;
      setState(() => _resumes = list);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _createNew() {
    final quota = context.read<AuthProvider>().weeklyQuota;
    if (quota.isResumeLimitReached) {
      showWeeklyLimitModal(context: context, limitType: 'resume', quota: quota);
      return;
    }
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const BuilderScreen()))
        .then((_) => _load());
  }

  Future<void> _exportPdf(ResumeModel resume) async {
    if (resume.id == null) return;
    setState(() => _exportingId = resume.id);
    try {
      final full =
          await context.read<AuthProvider>().apiService.getResumeById(resume.id!);
      await ResumePdfGenerator.generateAndSharePdf(full);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('PDF error: $e')));
    } finally {
      if (mounted) setState(() => _exportingId = null);
    }
  }

  Future<void> _deleteResume(ResumeModel resume) async {
    if (resume.id == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.space900,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: AppColors.rose500.withValues(alpha: 0.4)),
        ),
        title: const Text('Delete Resume?', style: TextStyle(color: Colors.white)),
        content: Text(
          'Are you sure you want to permanently delete "${resume.title}"?',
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
      await context.read<AuthProvider>().apiService.deleteResume(resume.id!);
      if (!mounted) return;
      setState(() => _resumes.removeWhere((r) => r.id == resume.id));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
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
      appBar: const ResumindAppBar(currentRoute: '/resumes', showBackButton: true),
      endDrawer: const ResumindDrawer(currentRoute: '/resumes'),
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
              glowColor: AppColors.electric600,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: AppColors.electric600.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(13),
                          border: Border.all(
                            color: AppColors.electric400.withValues(alpha: 0.35),
                          ),
                        ),
                        child: const Icon(
                          LucideIcons.files,
                          size: 20,
                          color: AppColors.electric400,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'My Saved Resumes',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 21,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.3,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Edit unlimited times or export crisp vector A4 PDFs anytime.',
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
                    onPressed: _createNew,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(LucideIcons.plus, size: 17),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            'Create New Resume (${quota.resumesRemaining}/${quota.resumesLimit} left)',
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
                    label: 'Loading saved resumes...',
                  ),
                ),
              )
            else if (_resumes.isEmpty)
              AppEmptyStateCard(
                icon: LucideIcons.fileText,
                title: 'No Saved Resumes Yet',
                subtitle: 'Tap "Create New Resume" above to start designing in our A4 studio.',
                actionLabel: '+ Create New Resume',
                onAction: _createNew,
              )
            else
              ..._resumes.map((r) {
                final accent = parseHexColor(r.accentColor);
                final exporting = _exportingId == r.id;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: GlassPanel(
                    fillColor: AppColors.space850,
                    padding: const EdgeInsets.all(16),
                    borderRadius: 18,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Container(
                                width: 4,
                                decoration: BoxDecoration(
                                  color: accent,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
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
                                              fontWeight: FontWeight.w800,
                                              fontSize: 15.5,
                                              letterSpacing: -0.2,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 9,
                                            vertical: 3.5,
                                          ),
                                          decoration: BoxDecoration(
                                            color: accent.withValues(alpha: 0.16),
                                            borderRadius: BorderRadius.circular(999),
                                            border: Border.all(
                                              color: accent.withValues(alpha: 0.4),
                                            ),
                                          ),
                                          child: Text(
                                            r.selectedTemplate.toUpperCase(),
                                            style: TextStyle(
                                              color: Color.lerp(accent, Colors.white, 0.35),
                                              fontSize: 10,
                                              fontWeight: FontWeight.w800,
                                              letterSpacing: 0.4,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    if (r.targetRole.trim().isNotEmpty) ...[
                                      const SizedBox(height: 4),
                                      Text(
                                        r.targetRole,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: AppColors.slate300,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ],
                                    const SizedBox(height: 4),
                                    Text(
                                      'Last updated ${_formatDate(r.updatedAt ?? r.createdAt)}',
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
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: AppCardActionButton(
                                icon: LucideIcons.download,
                                label: 'Export PDF',
                                isLoading: exporting,
                                onPressed: () => _exportPdf(r),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: AppCardActionButton(
                                icon: LucideIcons.pencil,
                                label: 'Edit',
                                primary: true,
                                onPressed: () => Navigator.of(context)
                                    .push(
                                      MaterialPageRoute(
                                        builder: (_) => BuilderScreen(resumeId: r.id),
                                      ),
                                    )
                                    .then((_) => _load()),
                              ),
                            ),
                            const SizedBox(width: 8),
                            AppSquareIconButton(
                              icon: LucideIcons.trash2,
                              color: AppColors.rose400,
                              onPressed: () => _deleteResume(r),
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
