import 'package:flutter/material.dart';
import '../config/app_icons.dart';
import 'package:provider/provider.dart';

import '../config/theme.dart';
import '../models/analysis_model.dart';
import '../models/resume_model.dart';
import '../providers/auth_provider.dart';
import '../services/api_service.dart';
import '../services/document_parser_service.dart';
import '../services/pdf_generator_service.dart';
import '../widgets/a4_resume_viewport.dart';
import '../widgets/color_picker_modal.dart';
import '../widgets/glass_panel.dart';
import '../widgets/navbar_drawer.dart';
import '../widgets/resumind_bottom_nav.dart';
import '../widgets/weekly_limit_modal.dart';

class BuilderScreen extends StatefulWidget {
  final String? resumeId;

  const BuilderScreen({super.key, this.resumeId});

  @override
  State<BuilderScreen> createState() => _BuilderScreenState();
}

class _BuilderScreenState extends State<BuilderScreen> {
  ResumeModel _resume = ResumeModel.empty();
  bool _loading = false;
  bool _saving = false;
  bool _exporting = false;
  bool _importingAi = false;
  bool _previewMode = false;
  int _activeTab = 0;
  int _aiRevision = 0;

  late final TextEditingController _titleCtrl;

  static const _tabs = [
    (label: 'Contact', icon: LucideIcons.user),
    (label: 'Summary', icon: LucideIcons.alignLeft),
    (label: 'Experience', icon: LucideIcons.briefcase),
    (label: 'Skills', icon: LucideIcons.cpu),
    (label: 'Projects', icon: LucideIcons.folderGit2),
    (label: 'Education', icon: LucideIcons.graduationCap),
    (label: 'Certs', icon: LucideIcons.award),
  ];

  @override
  void initState() {
    super.initState();
    _titleCtrl = TextEditingController(text: _resume.title);
    if (widget.resumeId != null && widget.resumeId!.isNotEmpty) {
      _loadExistingResume(widget.resumeId!);
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadExistingResume(String id) async {
    setState(() => _loading = true);
    try {
      final loaded = await context.read<AuthProvider>().apiService.getResumeById(id);
      if (!mounted) return;
      setState(() {
        _resume = loaded;
        _titleCtrl.text = loaded.title;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _saveResume() async {
    final auth = context.read<AuthProvider>();
    final isNew = _resume.id == null || _resume.id!.isEmpty;

    if (isNew && auth.weeklyQuota.isResumeLimitReached) {
      showWeeklyLimitModal(
        context: context,
        limitType: 'resume',
        quota: auth.weeklyQuota,
      );
      return;
    }

    setState(() => _saving = true);
    try {
      final payload = _resume.copyWith(
        title: _titleCtrl.text.trim().isEmpty
            ? 'My Professional Resume'
            : _titleCtrl.text.trim(),
      );

      if (isNew) {
        final created = await auth.apiService.createResume(payload);
        auth.updateQuota(created.quota);
        if (!mounted) return;
        setState(() => _resume = created.resume);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Resume saved to your Candidate Hub!')),
        );
      } else {
        final updated = await auth.apiService.updateResume(_resume.id!, payload);
        if (!mounted) return;
        setState(() => _resume = updated);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Resume changes saved!')),
        );
      }
    } on ApiException catch (e) {
      if (e.quota != null) auth.updateQuota(e.quota);
      if (!mounted) return;
      if (e.isWeeklyLimitReached) {
        showWeeklyLimitModal(
          context: context,
          limitType: e.limitType ?? 'resume',
          quota: e.quota ?? auth.weeklyQuota,
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _exportPdf() async {
    setState(() => _exporting = true);
    try {
      final current = _resume.copyWith(
        title: _titleCtrl.text.trim().isEmpty
            ? 'My Professional Resume'
            : _titleCtrl.text.trim(),
      );
      await ResumePdfGenerator.generateAndSharePdf(current);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not export PDF: $e')),
      );
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  void _openAiCoachSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _AiCoachSheet(
        resume: _resume,
        onApplySummary: (newSummary) {
          setState(() {
            _resume = _resume.copyWith(summary: newSummary);
            _aiRevision++;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Proposed summary applied to resume.')),
          );
        },
        onApplyBullet: (original, improved) {
          final updatedExp = _resume.experience.map((exp) {
            final idx = exp.bullets.indexWhere(
              (b) => b.trim().toLowerCase() == original.trim().toLowerCase(),
            );
            if (idx != -1) {
              final next = List<String>.from(exp.bullets);
              next[idx] = improved;
              return exp.copyWith(bullets: next);
            }
            return exp;
          }).toList();
          setState(() {
            _resume = _resume.copyWith(experience: updatedExp);
            _aiRevision++;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Upgraded bullet applied to experience.')),
          );
        },
      ),
    );
  }

  Future<void> _importExistingResumeViaAi() async {
    setState(() => _importingAi = true);
    try {
      final file = await DocumentParserService().pickAndExtractResume();
      if (file == null || !mounted) return;
      final parsed = await context
          .read<AuthProvider>()
          .apiService
          .parseResume(file.extractedText);
      if (!mounted) return;

      final confirmed = await showModalBottomSheet<bool>(
        context: context,
        backgroundColor: Colors.transparent,
        isScrollControlled: true,
        builder: (ctx) => Container(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
          decoration: BoxDecoration(
            color: AppColors.space950,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            border: Border(
              top: BorderSide(color: AppColors.electric500.withValues(alpha: 0.4)),
            ),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      LucideIcons.sparkles,
                      size: 18,
                      color: AppColors.electric400,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'AI Parsed "${file.fileName}"',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  'Review extracted sections before replacing current Builder fields:',
                  style: const TextStyle(color: AppColors.slate400, fontSize: 12.5),
                ),
                const SizedBox(height: 12),
                GlassPanel(
                  fillColor: AppColors.space850,
                  padding: const EdgeInsets.all(14),
                  borderRadius: 16,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Name: ${parsed.personalInfo.fullName.isEmpty ? "Not detected" : parsed.personalInfo.fullName}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Role: ${parsed.targetRole.isEmpty ? "Not detected" : parsed.targetRole}',
                        style: const TextStyle(color: AppColors.slate300, fontSize: 12.5),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Experience: ${parsed.experience.length}  •  Education: ${parsed.education.length}  •  Projects: ${parsed.projects.length}  •  Skill Groups: ${parsed.skills.length}',
                        style: const TextStyle(
                          color: AppColors.electric400,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (parsed.summary.trim().isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          parsed.summary.trim(),
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.slate400,
                            fontSize: 12,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: SecondaryGlassBtn(
                        label: 'Cancel',
                        height: 46,
                        fullWidth: true,
                        onPressed: () => Navigator.of(ctx).pop(false),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Btn3D(
                        height: 46,
                        fullWidth: true,
                        onPressed: () => Navigator.of(ctx).pop(true),
                        child: const Text('Populate Builder'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );

      if (confirmed == true && mounted) {
        setState(() {
          _resume = parsed.copyWith(
            id: _resume.id,
            selectedTemplate: _resume.selectedTemplate,
            accentColor: _resume.accentColor,
          );
          _titleCtrl.text = parsed.title;
          _aiRevision++;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Resume imported! Review each tab and tap Save.'),
          ),
        );
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    } finally {
      if (mounted) setState(() => _importingAi = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final quota = context.watch<AuthProvider>().weeklyQuota;
    final isNew = _resume.id == null || _resume.id!.isEmpty;

    return Scaffold(
      backgroundColor: AppColors.space950,
      appBar: const ResumindAppBar(currentRoute: '/builder', showBackButton: true),
      endDrawer: const ResumindDrawer(currentRoute: '/builder'),
      bottomNavigationBar: const ResumindBottomNav(currentRoute: '/builder'),
      body: _loading
          ? const Center(
              child: ResumindLoader(
                size: 56,
                label: 'Opening A4 studio...',
              ),
            )
          : Column(
              children: [
                // Compact Sticky Top Controls Card
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                  decoration: BoxDecoration(
                    color: AppColors.space950,
                    border: Border(
                      bottom: BorderSide(
                        color: Colors.white.withValues(alpha: 0.10),
                      ),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Row 1: Compact Resume Title + quota badge + scrollable templates
                      Row(
                        children: [
                          Expanded(
                            child: SizedBox(
                              height: 36,
                              child: TextField(
                                controller: _titleCtrl,
                                onChanged: (v) => _resume = _resume.copyWith(title: v),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                                decoration: InputDecoration(
                                  hintText: 'Resume Title',
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 8,
                                  ),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                    borderSide: BorderSide(
                                      color: Colors.white.withValues(alpha: 0.14),
                                    ),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                    borderSide: BorderSide(
                                      color: Colors.white.withValues(alpha: 0.14),
                                    ),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                    borderSide: const BorderSide(
                                      color: AppColors.electric500,
                                      width: 1.5,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          if (isNew) ...[
                            const SizedBox(width: 8),
                            Container(
                              height: 36,
                              padding: const EdgeInsets.symmetric(horizontal: 9),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: quota.isResumeLimitReached
                                    ? AppColors.amber500.withValues(alpha: 0.16)
                                    : AppColors.electric600.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: quota.isResumeLimitReached
                                      ? AppColors.amber400.withValues(alpha: 0.5)
                                      : AppColors.electric500.withValues(alpha: 0.45),
                                ),
                              ),
                              child: Text(
                                '${quota.resumesRemaining}/${quota.resumesLimit} left',
                                style: TextStyle(
                                  color: quota.isResumeLimitReached
                                      ? AppColors.amber400
                                      : AppColors.electric400,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(width: 8),
                          SizedBox(
                            height: 36,
                            child: OutlinedButton.icon(
                              onPressed: _importingAi ? null : _importExistingResumeViaAi,
                              icon: _importingAi
                                  ? const SizedBox(
                                      width: 13,
                                      height: 13,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: AppColors.electric400,
                                      ),
                                    )
                                  : const Icon(
                                      LucideIcons.uploadCloud,
                                      size: 14,
                                      color: AppColors.electric400,
                                    ),
                              label: Text(
                                _importingAi ? 'Parsing...' : 'AI Import',
                                style: const TextStyle(
                                  color: AppColors.electric400,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(horizontal: 10),
                                backgroundColor: AppColors.space900,
                                side: BorderSide(
                                  color: AppColors.electric500.withValues(alpha: 0.45),
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      TemplateSelectorRow(
                        selectedTemplate: _resume.selectedTemplate,
                        showNewBadges: false,
                        onSelected: (tpl) => setState(
                          () => _resume = _resume.copyWith(selectedTemplate: tpl),
                        ),
                      ),
                      const SizedBox(height: 8),

                      // Row 2: 5 equal-height 38px action buttons on a single line
                      Row(
                        children: [
                          Expanded(
                            child: _CompactActionBtn(
                              icon: _previewMode ? LucideIcons.pencil : LucideIcons.eye,
                              label: _previewMode ? 'Edit' : 'Preview',
                              active: _previewMode,
                              onTap: () => setState(() => _previewMode = !_previewMode),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: ColorPickerTriggerButton(
                              currentHex: _resume.accentColor,
                              height: 38,
                              expanded: true,
                              onColorSelected: (hex) => setState(
                                () => _resume = _resume.copyWith(accentColor: hex),
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: _CompactActionBtn(
                              icon: LucideIcons.sparkles,
                              label: 'AI Coach',
                              accentColor: AppColors.electric400,
                              onTap: _openAiCoachSheet,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: _CompactActionBtn(
                              icon: LucideIcons.save,
                              label: 'Save',
                              primary: true,
                              loading: _saving,
                              onTap: _saveResume,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: _CompactActionBtn(
                              icon: LucideIcons.download,
                              label: 'PDF',
                              loading: _exporting,
                              onTap: _exportPdf,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Horizontal Section Navigation Tabs (shown in Edit mode)
                if (!_previewMode)
                  Container(
                    height: 50,
                    decoration: BoxDecoration(
                      color: AppColors.space950,
                      border: Border(
                        bottom: BorderSide(
                          color: Colors.white.withValues(alpha: 0.06),
                        ),
                      ),
                    ),
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                      itemCount: _tabs.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 7),
                      itemBuilder: (_, idx) {
                        final tab = _tabs[idx];
                        final active = _activeTab == idx;
                        return InkWell(
                          onTap: () => setState(() => _activeTab = idx),
                          borderRadius: BorderRadius.circular(11),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            decoration: BoxDecoration(
                              gradient: active
                                  ? const LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [AppColors.electric500, AppColors.electric600],
                                    )
                                  : null,
                              color: active ? null : AppColors.space900,
                              borderRadius: BorderRadius.circular(11),
                              border: Border.all(
                                color: active
                                    ? Colors.white.withValues(alpha: 0.22)
                                    : Colors.white.withValues(alpha: 0.12),
                              ),
                              boxShadow: active
                                  ? [
                                      BoxShadow(
                                        color: AppColors.electric600.withValues(alpha: 0.36),
                                        blurRadius: 12,
                                        offset: const Offset(0, 3),
                                      ),
                                    ]
                                  : null,
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  tab.icon,
                                  size: 14,
                                  color: active ? Colors.white : AppColors.slate400,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  tab.label,
                                  style: TextStyle(
                                    color: active ? Colors.white : AppColors.slate300,
                                    fontSize: 12,
                                    fontWeight: active ? FontWeight.w700 : FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),

                // Main Body: Live A4 Preview or Active Section Form
                Expanded(
                  child: _previewMode
                      ? SingleChildScrollView(
                          padding: const EdgeInsets.all(14),
                          child: A4ResumeViewport(data: _resume),
                        )
                      : SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 36),
                          child: KeyedSubtree(
                            key: ValueKey('section-$_activeTab-$_aiRevision'),
                            child: _buildActiveSection(),
                          ),
                        ),
                ),
              ],
            ),
    );
  }

  Widget _buildActiveSection() {
    switch (_activeTab) {
      case 0:
        return _buildContactSection();
      case 1:
        return _buildSummarySection();
      case 2:
        return _buildExperienceSection();
      case 3:
        return _buildSkillsSection();
      case 4:
        return _buildProjectsSection();
      case 5:
        return _buildEducationSection();
      case 6:
        return _buildCertificationsSection();
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _buildContactSection() {
    final p = _resume.personalInfo;
    return GlassPanel(
      fillColor: AppColors.space850,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _EditorHeader(
            'Contact & Target Role',
            'Essential details shown in your A4 header.',
            icon: LucideIcons.user,
          ),
          _LabeledInput(
            label: 'Full Name',
            initialValue: p.fullName,
            hint: 'e.g., Daniyal Ahmed',
            onChanged: (v) => setState(
              () => _resume = _resume.copyWith(personalInfo: p.copyWith(fullName: v)),
            ),
          ),
          _LabeledInput(
            label: 'Target Job Title / Role',
            initialValue: _resume.targetRole,
            hint: 'e.g., Senior Full Stack Engineer',
            onChanged: (v) => setState(() => _resume = _resume.copyWith(targetRole: v)),
          ),
                  Row(
                    children: [
                      Expanded(
                        child: _LabeledInput(
                          label: 'Email Address',
                          initialValue: p.email,
                          hint: 'you@example.com',
                          keyboardType: TextInputType.emailAddress,
                          onChanged: (v) => setState(
                            () => _resume = _resume.copyWith(personalInfo: p.copyWith(email: v)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _LabeledInput(
                          label: 'Phone Number',
                          initialValue: p.phone,
                          hint: '+92 300 1234567',
                          keyboardType: TextInputType.phone,
                          onChanged: (v) => setState(
                            () => _resume = _resume.copyWith(personalInfo: p.copyWith(phone: v)),
                          ),
                        ),
                      ),
                    ],
                  ),
                  _LabeledInput(
                    label: 'Location',
                    initialValue: p.location,
                    hint: 'City, Country (Remote)',
                    onChanged: (v) => setState(
                      () => _resume = _resume.copyWith(personalInfo: p.copyWith(location: v)),
                    ),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: _LabeledInput(
                          label: 'LinkedIn',
                          initialValue: p.linkedin,
                          hint: 'linkedin.com/in/user',
                          onChanged: (v) => setState(
                            () => _resume = _resume.copyWith(personalInfo: p.copyWith(linkedin: v)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _LabeledInput(
                          label: 'GitHub',
                          initialValue: p.github,
                          hint: 'github.com/user',
                          onChanged: (v) => setState(
                            () => _resume = _resume.copyWith(personalInfo: p.copyWith(github: v)),
                          ),
                        ),
                      ),
                    ],
                  ),
          _LabeledInput(
            label: 'Portfolio / Website',
            initialValue: p.website,
            hint: 'm-daniyal.vercel.app',
            onChanged: (v) => setState(
              () => _resume = _resume.copyWith(personalInfo: p.copyWith(website: v)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummarySection() {
    final charCount = _resume.summary.trim().length;
    return GlassPanel(
      fillColor: AppColors.space850,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Expanded(
                child: _EditorHeader(
                  'Professional Summary',
                  '2–4 crisp sentences highlighting your years of experience, core domain, and verified impact.',
                  icon: LucideIcons.alignLeft,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.space900,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: AppColors.electric500.withValues(alpha: 0.28),
                  ),
                ),
                child: Text(
                  '$charCount chars',
                  style: const TextStyle(
                    color: AppColors.slate300,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          TextFormField(
            key: ValueKey('summary-$_aiRevision'),
            initialValue: _resume.summary,
            minLines: 6,
            maxLines: 10,
            textAlignVertical: TextAlignVertical.top,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13.8,
              height: 1.52,
            ),
            onChanged: (v) => setState(() => _resume = _resume.copyWith(summary: v)),
            decoration: const InputDecoration(
              hintText:
                  'Results-driven software engineer with 5+ years designing high-throughput cloud and mobile systems...',
              alignLabelWithHint: true,
              contentPadding: EdgeInsets.all(15),
            ),
          ),
          const SizedBox(height: 14),
          SecondaryGlassBtn(
            icon: LucideIcons.sparkles,
            label: 'Polish Summary with AI Coach',
            height: 46,
            fullWidth: true,
            onPressed: _openAiCoachSheet,
          ),
        ],
      ),
    );
  }

  Widget _buildExperienceSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ...List.generate(_resume.experience.length, (index) {
          final exp = _resume.experience[index];
          return Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: GlassPanel(
              fillColor: AppColors.space850,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.electric600.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: AppColors.electric400.withValues(alpha: 0.32),
                          ),
                        ),
                        child: Text(
                          'Experience #${index + 1}',
                          style: const TextStyle(
                            color: AppColors.electric400,
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      const Spacer(),
                      AppSquareIconButton(
                        size: 34,
                        icon: LucideIcons.trash2,
                        color: AppColors.rose400,
                        onPressed: () {
                          final list = List<ExperienceItem>.from(_resume.experience)
                            ..removeAt(index);
                          setState(() => _resume = _resume.copyWith(experience: list));
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _LabeledInput(
                    key: ValueKey('exp-role-${exp.id}'),
                    label: 'Job Title / Role',
                    initialValue: exp.role,
                    hint: 'Senior Developer',
                    onChanged: (v) => _updateExp(index, exp.copyWith(role: v)),
                  ),
                  _LabeledInput(
                    key: ValueKey('exp-company-${exp.id}'),
                    label: 'Company',
                    initialValue: exp.company,
                    hint: 'Acme Corp',
                    onChanged: (v) => _updateExp(index, exp.copyWith(company: v)),
                  ),
                  _LabeledInput(
                    key: ValueKey('exp-loc-${exp.id}'),
                    label: 'Location',
                    initialValue: exp.location,
                    hint: 'Remote / City',
                    onChanged: (v) => _updateExp(index, exp.copyWith(location: v)),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: _LabeledInput(
                          key: ValueKey('exp-start-${exp.id}'),
                          label: 'Start Date',
                          initialValue: exp.startDate,
                          hint: 'Jan 2022',
                          onChanged: (v) => _updateExp(index, exp.copyWith(startDate: v)),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _LabeledInput(
                          key: ValueKey('exp-end-${exp.id}-${exp.current}'),
                          label: 'End Date',
                          initialValue: exp.current ? 'Present' : exp.endDate,
                          hint: 'Dec 2025',
                          enabled: !exp.current,
                          onChanged: (v) => _updateExp(index, exp.copyWith(endDate: v)),
                        ),
                      ),
                    ],
                  ),
                  CheckboxListTile(
                    value: exp.current,
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    activeColor: AppColors.electric600,
                    title: const Text(
                      'I currently work here',
                      style: TextStyle(color: AppColors.slate200, fontSize: 13),
                    ),
                    onChanged: (val) =>
                        _updateExp(index, exp.copyWith(current: val ?? false)),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Impact Bullets',
                    style: TextStyle(
                      color: AppColors.slate200,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...List.generate(exp.bullets.length, (bIdx) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: TextFormField(
                              key: ValueKey('exp-b-${exp.id}-$bIdx-$_aiRevision'),
                              initialValue: exp.bullets[bIdx],
                              minLines: 2,
                              maxLines: 4,
                              textAlignVertical: TextAlignVertical.top,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13.5,
                                height: 1.48,
                              ),
                              onChanged: (v) {
                                final next = List<String>.from(exp.bullets);
                                next[bIdx] = v;
                                _updateExp(index, exp.copyWith(bullets: next), rebuild: false);
                              },
                              decoration: const InputDecoration(
                                hintText: 'Led architecture reducing latency by 40%...',
                                prefixText: '• ',
                                prefixStyle: TextStyle(
                                  color: AppColors.electric400,
                                  fontWeight: FontWeight.w800,
                                ),
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 12,
                                ),
                              ),
                            ),
                          ),
                          if (exp.bullets.length > 1) ...[
                            const SizedBox(width: 6),
                            SizedBox(
                              width: 36,
                              height: 36,
                              child: IconButton(
                                padding: EdgeInsets.zero,
                                icon: const Icon(
                                  LucideIcons.x,
                                  size: 16,
                                  color: AppColors.slate400,
                                ),
                                style: IconButton.styleFrom(
                                  backgroundColor: AppColors.space900,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                onPressed: () {
                                  final next = List<String>.from(exp.bullets)
                                    ..removeAt(bIdx);
                                  _updateExp(index, exp.copyWith(bullets: next));
                                },
                              ),
                            ),
                          ],
                        ],
                      ),
                    );
                  }),
                  TextButton.icon(
                    onPressed: () {
                      final next = List<String>.from(exp.bullets)..add('');
                      _updateExp(index, exp.copyWith(bullets: next));
                    },
                    icon: const Icon(LucideIcons.plus, size: 15),
                    label: const Text('Add Bullet Point'),
                    style: TextButton.styleFrom(foregroundColor: AppColors.electric400),
                  ),
                ],
              ),
            ),
          );
        }),
        Btn3D(
          fullWidth: true,
          onPressed: () {
            final next = List<ExperienceItem>.from(_resume.experience)
              ..add(
                ExperienceItem(
                  id: 'exp-${DateTime.now().microsecondsSinceEpoch}',
                  bullets: const [''],
                ),
              );
            setState(() => _resume = _resume.copyWith(experience: next));
          },
          child: const Text('+ Add Experience Role'),
        ),
      ],
    );
  }

  void _updateExp(int idx, ExperienceItem item, {bool rebuild = true}) {
    final list = List<ExperienceItem>.from(_resume.experience);
    list[idx] = item;
    if (rebuild) {
      setState(() => _resume = _resume.copyWith(experience: list));
    } else {
      _resume = _resume.copyWith(experience: list);
    }
  }

  Widget _buildSkillsSection() {
    return Column(
      children: [
        ...List.generate(_resume.skills.length, (index) {
          final group = _resume.skills[index];
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: GlassPanel(
              fillColor: AppColors.space850,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.electric600.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: AppColors.electric400.withValues(alpha: 0.32),
                          ),
                        ),
                        child: Text(
                          'Skill Group #${index + 1}',
                          style: const TextStyle(
                            color: AppColors.electric400,
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      const Spacer(),
                      AppSquareIconButton(
                        size: 34,
                        icon: LucideIcons.trash2,
                        color: AppColors.rose400,
                        onPressed: () {
                          final list = List<SkillGroup>.from(_resume.skills)..removeAt(index);
                          setState(() => _resume = _resume.copyWith(skills: list));
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _LabeledInput(
                    key: ValueKey('skill-cat-$index'),
                    label: 'Category Name',
                    initialValue: group.category,
                    hint: 'Technical Skills',
                    onChanged: (v) {
                      final list = List<SkillGroup>.from(_resume.skills);
                      list[index] = group.copyWith(category: v);
                      _resume = _resume.copyWith(skills: list);
                    },
                  ),
                  _LabeledInput(
                    key: ValueKey('skill-items-$index'),
                    label: 'Skills (comma separated)',
                    initialValue: group.items.join(', '),
                    hint: 'Flutter, React, Node.js, TypeScript',
                    onChanged: (v) {
                      final items = v
                          .split(',')
                          .map((s) => s.trim())
                          .where((s) => s.isNotEmpty)
                          .toList();
                      final list = List<SkillGroup>.from(_resume.skills);
                      list[index] = group.copyWith(items: items);
                      _resume = _resume.copyWith(skills: list);
                    },
                  ),
                ],
              ),
            ),
          );
        }),
        Btn3D(
          fullWidth: true,
          onPressed: () {
            final list = List<SkillGroup>.from(_resume.skills)
              ..add(const SkillGroup(category: 'Tools & Platforms', items: []));
            setState(() => _resume = _resume.copyWith(skills: list));
          },
          child: const Text('+ Add Skill Category'),
        ),
      ],
    );
  }

  Widget _buildProjectsSection() {
    return Column(
      children: [
        ...List.generate(_resume.projects.length, (index) {
          final proj = _resume.projects[index];
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: GlassPanel(
              fillColor: AppColors.space850,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.electric600.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: AppColors.electric400.withValues(alpha: 0.32),
                          ),
                        ),
                        child: Text(
                          'Project #${index + 1}',
                          style: const TextStyle(
                            color: AppColors.electric400,
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      const Spacer(),
                      AppSquareIconButton(
                        size: 34,
                        icon: LucideIcons.trash2,
                        color: AppColors.rose400,
                        onPressed: () {
                          final list = List<ProjectItem>.from(_resume.projects)..removeAt(index);
                          setState(() => _resume = _resume.copyWith(projects: list));
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _LabeledInput(
                    key: ValueKey('proj-name-${proj.id}'),
                    label: 'Project Name',
                    initialValue: proj.name,
                    hint: 'Resumind AI',
                    onChanged: (v) => _updateProject(index, proj.copyWith(name: v)),
                  ),
                  _LabeledInput(
                    key: ValueKey('proj-link-${proj.id}'),
                    label: 'Link / Repo',
                    initialValue: proj.link,
                    hint: 'github.com/user/project',
                    onChanged: (v) => _updateProject(index, proj.copyWith(link: v)),
                  ),
                  _LabeledInput(
                    key: ValueKey('proj-tech-${proj.id}'),
                    label: 'Technologies Used (comma separated)',
                    initialValue: proj.technologies.join(', '),
                    hint: 'Flutter, Node.js, REST APIs',
                    onChanged: (v) {
                      final techs = v
                          .split(',')
                          .map((s) => s.trim())
                          .where((s) => s.isNotEmpty)
                          .toList();
                      _updateProject(index, proj.copyWith(technologies: techs));
                    },
                  ),
                  _LabeledInput(
                    key: ValueKey('proj-desc-${proj.id}'),
                    label: 'Brief Description',
                    initialValue: proj.description,
                    hint: 'Explain what you built and the measurable impact...',
                    maxLines: 3,
                    onChanged: (v) => _updateProject(index, proj.copyWith(description: v)),
                  ),
                ],
              ),
            ),
          );
        }),
        Btn3D(
          fullWidth: true,
          onPressed: () {
            final list = List<ProjectItem>.from(_resume.projects)
              ..add(ProjectItem(id: 'proj-${DateTime.now().microsecondsSinceEpoch}'));
            setState(() => _resume = _resume.copyWith(projects: list));
          },
          child: const Text('+ Add Featured Project'),
        ),
      ],
    );
  }

  void _updateProject(int idx, ProjectItem item) {
    final list = List<ProjectItem>.from(_resume.projects);
    list[idx] = item;
    _resume = _resume.copyWith(projects: list);
  }

  Widget _buildEducationSection() {
    return Column(
      children: [
        ...List.generate(_resume.education.length, (index) {
          final edu = _resume.education[index];
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: GlassPanel(
              fillColor: AppColors.space850,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.electric600.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: AppColors.electric400.withValues(alpha: 0.32),
                          ),
                        ),
                        child: Text(
                          'Education #${index + 1}',
                          style: const TextStyle(
                            color: AppColors.electric400,
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      const Spacer(),
                      AppSquareIconButton(
                        size: 34,
                        icon: LucideIcons.trash2,
                        color: AppColors.rose400,
                        onPressed: () {
                          final list = List<EducationItem>.from(_resume.education)..removeAt(index);
                          setState(() => _resume = _resume.copyWith(education: list));
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _LabeledInput(
                    key: ValueKey('edu-inst-${edu.id}'),
                    label: 'Institution',
                    initialValue: edu.institution,
                    hint: 'FAST NUCES',
                    onChanged: (v) => _updateEdu(index, edu.copyWith(institution: v)),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: _LabeledInput(
                          key: ValueKey('edu-deg-${edu.id}'),
                          label: 'Degree',
                          initialValue: edu.degree,
                          hint: 'B.S.',
                          onChanged: (v) => _updateEdu(index, edu.copyWith(degree: v)),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _LabeledInput(
                          key: ValueKey('edu-field-${edu.id}'),
                          label: 'Field of Study',
                          initialValue: edu.fieldOfStudy,
                          hint: 'Computer Science',
                          onChanged: (v) => _updateEdu(index, edu.copyWith(fieldOfStudy: v)),
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: _LabeledInput(
                          key: ValueKey('edu-start-${edu.id}'),
                          label: 'Start Year',
                          initialValue: edu.startDate,
                          hint: '2018',
                          onChanged: (v) => _updateEdu(index, edu.copyWith(startDate: v)),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _LabeledInput(
                          key: ValueKey('edu-end-${edu.id}'),
                          label: 'End Year',
                          initialValue: edu.endDate,
                          hint: '2022',
                          onChanged: (v) => _updateEdu(index, edu.copyWith(endDate: v)),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _LabeledInput(
                          key: ValueKey('edu-gpa-${edu.id}'),
                          label: 'GPA',
                          initialValue: edu.gpa,
                          hint: '3.8',
                          onChanged: (v) => _updateEdu(index, edu.copyWith(gpa: v)),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        }),
        Btn3D(
          fullWidth: true,
          onPressed: () {
            final list = List<EducationItem>.from(_resume.education)
              ..add(EducationItem(id: 'edu-${DateTime.now().microsecondsSinceEpoch}'));
            setState(() => _resume = _resume.copyWith(education: list));
          },
          child: const Text('+ Add Education'),
        ),
      ],
    );
  }

  void _updateEdu(int idx, EducationItem item) {
    final list = List<EducationItem>.from(_resume.education);
    list[idx] = item;
    _resume = _resume.copyWith(education: list);
  }

  Widget _buildCertificationsSection() {
    return Column(
      children: [
        ...List.generate(_resume.certifications.length, (index) {
          final cert = _resume.certifications[index];
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: GlassPanel(
              fillColor: AppColors.space850,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.electric600.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: AppColors.electric400.withValues(alpha: 0.32),
                          ),
                        ),
                        child: Text(
                          'Certification #${index + 1}',
                          style: const TextStyle(
                            color: AppColors.electric400,
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      const Spacer(),
                      AppSquareIconButton(
                        size: 34,
                        icon: LucideIcons.trash2,
                        color: AppColors.rose400,
                        onPressed: () {
                          final list = List<CertificationItem>.from(_resume.certifications)
                            ..removeAt(index);
                          setState(() => _resume = _resume.copyWith(certifications: list));
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _LabeledInput(
                    key: ValueKey('cert-name-${cert.id}'),
                    label: 'Certification Name',
                    initialValue: cert.name,
                    hint: 'AWS Certified Solutions Architect',
                    onChanged: (v) => _updateCert(index, cert.copyWith(name: v)),
                  ),
                  Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: _LabeledInput(
                          key: ValueKey('cert-issuer-${cert.id}'),
                          label: 'Issuer',
                          initialValue: cert.issuer,
                          hint: 'Amazon Web Services',
                          onChanged: (v) => _updateCert(index, cert.copyWith(issuer: v)),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _LabeledInput(
                          key: ValueKey('cert-date-${cert.id}'),
                          label: 'Year / Date',
                          initialValue: cert.date,
                          hint: '2024',
                          onChanged: (v) => _updateCert(index, cert.copyWith(date: v)),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        }),
        Btn3D(
          fullWidth: true,
          onPressed: () {
            final list = List<CertificationItem>.from(_resume.certifications)
              ..add(CertificationItem(id: 'cert-${DateTime.now().microsecondsSinceEpoch}'));
            setState(() => _resume = _resume.copyWith(certifications: list));
          },
          child: const Text('+ Add Certification'),
        ),
      ],
    );
  }

  void _updateCert(int idx, CertificationItem item) {
    final list = List<CertificationItem>.from(_resume.certifications);
    list[idx] = item;
    _resume = _resume.copyWith(certifications: list);
  }
}

class _CompactActionBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool active;
  final bool primary;
  final bool loading;
  final Color? accentColor;

  const _CompactActionBtn({
    required this.icon,
    required this.label,
    required this.onTap,
    this.active = false,
    this.primary = false,
    this.loading = false,
    this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    final bg = primary
        ? AppColors.electric600
        : active
            ? AppColors.electric600.withValues(alpha: 0.22)
            : AppColors.space900;
    final border = primary || active
        ? AppColors.electric500
        : Colors.white.withValues(alpha: 0.14);
    final fg = primary ? Colors.white : (accentColor ?? Colors.white);

    return InkWell(
      onTap: loading ? null : onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        height: 38,
        padding: const EdgeInsets.symmetric(horizontal: 4),
        decoration: BoxDecoration(
          gradient: primary
              ? const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [AppColors.electric500, AppColors.electric600],
                )
              : null,
          color: primary ? null : bg,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: border),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (loading)
              const SizedBox(
                width: 12,
                height: 12,
                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
              )
            else
              Icon(icon, size: 13, color: fg),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: fg,
                  fontSize: 10.8,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EditorHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData? icon;

  const _EditorHeader(this.title, this.subtitle, {this.icon});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (icon != null) ...[
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppColors.space950,
                borderRadius: BorderRadius.circular(11),
                border: Border.all(
                  color: AppColors.electric500.withValues(alpha: 0.42),
                ),
              ),
              child: Icon(icon, size: 17, color: AppColors.electric400),
            ),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: AppColors.slate400,
                    fontSize: 12.2,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LabeledInput extends StatelessWidget {
  final String label;
  final String initialValue;
  final String hint;
  final ValueChanged<String> onChanged;
  final TextInputType? keyboardType;
  final int maxLines;
  final bool enabled;

  const _LabeledInput({
    super.key,
    required this.label,
    required this.initialValue,
    required this.hint,
    required this.onChanged,
    this.keyboardType,
    this.maxLines = 1,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    final isMultiline = maxLines > 1;
    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: AppColors.slate200,
              fontSize: 12.2,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.1,
            ),
          ),
          const SizedBox(height: 6),
          TextFormField(
            initialValue: initialValue,
            enabled: enabled,
            keyboardType: isMultiline ? TextInputType.multiline : keyboardType,
            minLines: isMultiline ? maxLines : 1,
            maxLines: isMultiline ? maxLines + 3 : 1,
            textAlignVertical:
                isMultiline ? TextAlignVertical.top : TextAlignVertical.center,
            onChanged: onChanged,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13.8,
              height: 1.48,
            ),
            decoration: InputDecoration(
              hintText: hint,
              alignLabelWithHint: isMultiline,
              contentPadding: isMultiline
                  ? const EdgeInsets.all(14)
                  : const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            ),
          ),
        ],
      ),
    );
  }
}

class _AiCoachSheet extends StatefulWidget {
  final ResumeModel resume;
  final ValueChanged<String> onApplySummary;
  final void Function(String original, String improved) onApplyBullet;

  const _AiCoachSheet({
    required this.resume,
    required this.onApplySummary,
    required this.onApplyBullet,
  });

  @override
  State<_AiCoachSheet> createState() => _AiCoachSheetState();
}

class _AiCoachSheetState extends State<_AiCoachSheet> {
  final _jdCtrl = TextEditingController();
  bool _loading = false;
  String? _error;
  AiImprovementProposal? _proposal;

  @override
  void initState() {
    super.initState();
    _jdCtrl.text = widget.resume.targetJobDescription;
  }

  @override
  void dispose() {
    _jdCtrl.dispose();
    super.dispose();
  }

  Future<void> _generateProposals() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final api = context.read<AuthProvider>().apiService;
      final result = await api.improveResume(
        resumeData: widget.resume,
        targetJobDescription: _jdCtrl.text.trim(),
        targetRole: widget.resume.targetRole,
      );
      if (!mounted) return;
      setState(() => _proposal = result);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'Could not generate proposals right now. Please try again.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (_, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: AppColors.space950,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
          ),
          child: Column(
            children: [
              Container(
                width: 44,
                height: 4,
                margin: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.slate500,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: Row(
                  children: [
                    const Icon(LucideIcons.sparkles, color: AppColors.electric400, size: 20),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'AI Resume Coach',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(LucideIcons.x, color: AppColors.slate400, size: 19),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),
              const Divider(),
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.fromLTRB(18, 10, 18, 28),
                  children: [
                    const Text(
                      'Optional Target Job Description',
                      style: TextStyle(
                        color: AppColors.slate200,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _jdCtrl,
                      minLines: 4,
                      maxLines: 6,
                      textAlignVertical: TextAlignVertical.top,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13.8,
                        height: 1.5,
                      ),
                      decoration: const InputDecoration(
                        hintText:
                            'Paste target job description for tailored truthful coaching...',
                        alignLabelWithHint: true,
                        contentPadding: EdgeInsets.all(14),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Btn3D(
                      fullWidth: true,
                      height: 48,
                      isLoading: _loading,
                      onPressed: _generateProposals,
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(LucideIcons.sparkles, size: 16),
                          SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              'Generate Truthful Proposals',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.rose500.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.rose500.withValues(alpha: 0.4)),
                        ),
                        child: Text(_error!, style: const TextStyle(color: AppColors.rose400, fontSize: 12.5)),
                      ),
                    ],
                    if (_proposal != null) ...[
                      const SizedBox(height: 20),
                      if (_proposal!.proposedSummary.trim().isNotEmpty) ...[
                        GlassPanel(
                          fillColor: AppColors.space850,
                          padding: const EdgeInsets.all(14),
                          borderRadius: 16,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Expanded(
                                    child: Text(
                                      'Proposed Executive Summary',
                                      style: TextStyle(
                                        color: AppColors.electric400,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 13.5,
                                      ),
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: () =>
                                        widget.onApplySummary(_proposal!.proposedSummary),
                                    style: TextButton.styleFrom(
                                      backgroundColor: AppColors.emerald500.withValues(alpha: 0.18),
                                      foregroundColor: AppColors.emerald400,
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                    ),
                                    child: const Text(
                                      'Apply to Resume',
                                      style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                _proposal!.proposedSummary,
                                style: const TextStyle(
                                  color: AppColors.slate200,
                                  fontSize: 13,
                                  height: 1.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                      ],

                      if (_proposal!.proposedBullets.isNotEmpty) ...[
                        const Text(
                          'Proposed Bullet Rewrites',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 14.5,
                          ),
                        ),
                        const SizedBox(height: 8),
                        ..._proposal!.proposedBullets.map(
                          (b) => Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: GlassPanel(
                              fillColor: AppColors.space850,
                              padding: const EdgeInsets.all(14),
                              borderRadius: 14,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          '${b.role} — ${b.company}',
                                          style: const TextStyle(
                                            color: AppColors.electric400,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                      TextButton(
                                        onPressed: () =>
                                            widget.onApplyBullet(b.original, b.improved),
                                        style: TextButton.styleFrom(
                                          backgroundColor: AppColors.emerald500.withValues(alpha: 0.18),
                                          foregroundColor: AppColors.emerald400,
                                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                        ),
                                        child: const Text(
                                          'Accept',
                                          style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.all(9),
                                    decoration: BoxDecoration(
                                      color: AppColors.rose500.withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      'Original: ${b.original}',
                                      style: const TextStyle(
                                        color: AppColors.rose400,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.all(9),
                                    decoration: BoxDecoration(
                                      color: AppColors.emerald500.withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      'Improved: ${b.improved}',
                                      style: const TextStyle(
                                        color: AppColors.emerald400,
                                        fontSize: 12.2,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  if (b.metricAddedOrActionVerb.trim().isNotEmpty) ...[
                                    const SizedBox(height: 5),
                                    Text(
                                      'Upgrade note: ${b.metricAddedOrActionVerb}',
                                      style: const TextStyle(
                                        color: AppColors.slate400,
                                        fontSize: 11.5,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],

                      if (_proposal!.targetedQuestions.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        GlassPanel(
                          fillColor: AppColors.space850,
                          borderColor: AppColors.amber500.withValues(alpha: 0.35),
                          padding: const EdgeInsets.all(14),
                          borderRadius: 16,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Row(
                                children: [
                                  Icon(LucideIcons.helpCircle, size: 16, color: AppColors.amber400),
                                  SizedBox(width: 7),
                                  Text(
                                    'Missing Facts — Questions for You',
                                    style: TextStyle(
                                      color: AppColors.amber400,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13.5,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              ..._proposal!.targetedQuestions.map(
                                (q) => Padding(
                                  padding: const EdgeInsets.only(bottom: 6),
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Text('• ', style: TextStyle(color: AppColors.amber400)),
                                      Expanded(
                                        child: Text(
                                          q,
                                          style: const TextStyle(
                                            color: AppColors.slate200,
                                            fontSize: 12.5,
                                            height: 1.45,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
