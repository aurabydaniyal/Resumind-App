import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../config/app_icons.dart';
import 'package:provider/provider.dart';

import '../config/theme.dart';
import '../models/resume_model.dart';
import '../models/resume_version_model.dart';
import '../providers/auth_provider.dart';
import '../services/api_service.dart';
import '../services/pdf_generator_service.dart';
import '../widgets/glass_panel.dart';
import '../widgets/navbar_drawer.dart';
import '../widgets/weekly_limit_modal.dart';
import 'builder_screen.dart';

class SavedResumesScreen extends StatefulWidget {
  final int initialTab;

  const SavedResumesScreen({super.key, this.initialTab = 0});

  @override
  State<SavedResumesScreen> createState() => _SavedResumesScreenState();
}

class _SavedResumesScreenState extends State<SavedResumesScreen> {
  late int _activeTab; // 0 = Master Resumes, 1 = Tailored Versions
  List<ResumeModel> _resumes = [];
  List<ResumeVersionModel> _versions = [];
  bool _loading = true;
  String? _error;
  String? _exportingId;
  String? _updatingVersionId;

  @override
  void initState() {
    super.initState();
    _activeTab = widget.initialTab.clamp(0, 1);
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final auth = context.read<AuthProvider>();
    if (!auth.isAuthenticated) {
      if (mounted) setState(() => _loading = false);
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
        auth.apiService
            .getResumeVersions()
            .catchError((_) => <ResumeVersionModel>[]),
      ]);
      if (!mounted) return;
      setState(() {
        _resumes = results[0] as List<ResumeModel>;
        _versions = results[1] as List<ResumeVersionModel>;
      });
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
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('PDF error: $e')));
    } finally {
      if (mounted) setState(() => _exportingId = null);
    }
  }

  Future<void> _exportVersionPdf(ResumeVersionModel version) async {
    setState(() => _exportingId = version.id);
    try {
      await ResumePdfGenerator.generateAndSharePdf(
        version.tailoredData.copyWith(title: version.title),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('PDF error: $e')));
    } finally {
      if (mounted) setState(() => _exportingId = null);
    }
  }

  Future<void> _toggleVersionApproval(ResumeVersionModel version) async {
    final nextStatus = version.isApproved ? 'draft' : 'approved';
    setState(() => _updatingVersionId = version.id);
    try {
      final updated = await context
          .read<AuthProvider>()
          .apiService
          .updateResumeVersion(version.id, approvalStatus: nextStatus);
      if (!mounted) return;
      setState(() {
        _versions =
            _versions.map((v) => v.id == version.id ? updated : v).toList();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            updated.isApproved
                ? 'Tailored version marked Approved!'
                : 'Moved back to Draft.',
          ),
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _updatingVersionId = null);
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
        title:
            const Text('Delete Resume?', style: TextStyle(color: Colors.white)),
        content: Text(
          'Are you sure you want to permanently delete "${resume.title}"?',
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
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> _deleteVersion(ResumeVersionModel version) async {
    try {
      await context
          .read<AuthProvider>()
          .apiService
          .deleteResumeVersion(version.id);
      if (!mounted) return;
      setState(() => _versions.removeWhere((v) => v.id == version.id));
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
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
      appBar:
          const ResumindAppBar(currentRoute: '/resumes', showBackButton: true),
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
                              'Manage master resumes & job-tailored snapshots.',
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
                  const SizedBox(height: 14),
                  // Segmented Tabs
                  Row(
                    children: [
                      Expanded(
                        child: _SegmentBtn(
                          label: 'Master Resumes (${_resumes.length})',
                          active: _activeTab == 0,
                          onTap: () => setState(() => _activeTab = 0),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _SegmentBtn(
                          label: 'Tailored Versions (${_versions.length})',
                          active: _activeTab == 1,
                          onTap: () => setState(() => _activeTab = 1),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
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
                child: Text(
                  _error!,
                  style: const TextStyle(color: AppColors.rose400),
                ),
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
            else if (_activeTab == 0)
              ..._buildMasterResumes()
            else
              ..._buildTailoredVersions(),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildMasterResumes() {
    if (_resumes.isEmpty) {
      return [
        AppEmptyStateCard(
          icon: LucideIcons.fileText,
          title: 'No Saved Resumes Yet',
          subtitle:
              'Tap "Create New Resume" above to start designing in our A4 studio.',
          actionLabel: '+ Create New Resume',
          onAction: _createNew,
        ),
      ];
    }

    return _resumes.map((r) {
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
    }).toList();
  }

  List<Widget> _buildTailoredVersions() {
    if (_versions.isEmpty) {
      return [
        AppEmptyStateCard(
          icon: LucideIcons.layers,
          title: 'No Tailored Versions Yet',
          subtitle:
              'Open any live job in Find Jobs and tap "Tailor Resume for Job" to generate a job-specific snapshot.',
          actionLabel: 'Browse Live Jobs',
          onAction: () => Navigator.of(context).pushNamed('/jobs'),
        ),
      ];
    }

    return _versions.map((v) {
      final approved = v.isApproved;
      final statusColor = approved ? AppColors.emerald400 : AppColors.amber400;
      final updating = _updatingVersionId == v.id;
      final exporting = _exportingId == v.id;

      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: GlassPanel(
          fillColor: AppColors.space850,
          padding: const EdgeInsets.all(16),
          borderRadius: 18,
          borderColor: approved
              ? AppColors.emerald400.withValues(alpha: 0.35)
              : Colors.white.withValues(alpha: 0.12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      v.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: statusColor.withValues(alpha: 0.45),
                      ),
                    ),
                    child: Text(
                      approved ? 'APPROVED' : 'DRAFT',
                      style: TextStyle(
                        color: statusColor,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              if (v.targetRole.isNotEmpty || v.companyName.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  [v.targetRole, v.companyName]
                      .where((s) => s.trim().isNotEmpty)
                      .join(' • '),
                  style: const TextStyle(
                    color: AppColors.electric400,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              if (v.changeSummary.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  v.changeSummary,
                  style: const TextStyle(
                    color: AppColors.slate300,
                    fontSize: 12.2,
                    height: 1.45,
                  ),
                ),
              ],
              if (v.validationWarnings.isNotEmpty) ...[
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.amber500.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: AppColors.amber400.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Verification Warnings',
                        style: TextStyle(
                          color: AppColors.amber400,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 3),
                      ...v.validationWarnings.map(
                        (w) => Text(
                          '• $w',
                          style: const TextStyle(
                            color: AppColors.amber400,
                            fontSize: 11.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: AppCardActionButton(
                      icon: LucideIcons.download,
                      label: 'Export PDF',
                      isLoading: exporting,
                      onPressed: () => _exportVersionPdf(v),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: AppCardActionButton(
                      icon: approved ? LucideIcons.pencil : LucideIcons.check,
                      label: approved ? 'Set Draft' : 'Approve',
                      primary: !approved,
                      isLoading: updating,
                      onPressed: () => _toggleVersionApproval(v),
                    ),
                  ),
                  const SizedBox(width: 8),
                  AppSquareIconButton(
                    icon: LucideIcons.trash2,
                    color: AppColors.rose400,
                    onPressed: () => _deleteVersion(v),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    }).toList();
  }
}

class _SegmentBtn extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _SegmentBtn({
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        height: 38,
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          gradient: active
              ? const LinearGradient(
                  colors: [AppColors.electric500, AppColors.electric600],
                )
              : null,
          color: active ? null : AppColors.space900,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: active
                ? Colors.white.withValues(alpha: 0.25)
                : Colors.white.withValues(alpha: 0.12),
          ),
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: active ? Colors.white : AppColors.slate300,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
