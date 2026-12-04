import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../config/app_icons.dart';
import '../config/theme.dart';
import '../models/analysis_model.dart';
import '../models/resume_model.dart';
import '../models/user_model.dart';
import '../providers/auth_provider.dart';
import '../services/api_service.dart';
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
  bool _savingProfile = false;
  bool _savingPrefs = false;
  bool _exportingData = false;

  // Profile controllers
  final _nameCtrl = TextEditingController();
  final _headlineCtrl = TextEditingController();
  final _locationCtrl = TextEditingController();
  final _bioCtrl = TextEditingController();
  final _linkedinCtrl = TextEditingController();
  final _githubCtrl = TextEditingController();
  final _websiteCtrl = TextEditingController();

  // Preferences controllers
  final _targetRolesCtrl = TextEditingController();
  final _prefLocationsCtrl = TextEditingController();
  final _minSalaryCtrl = TextEditingController();
  Set<String> _workplaceTypes = {};
  String _currency = 'USD';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadData());
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _headlineCtrl.dispose();
    _locationCtrl.dispose();
    _bioCtrl.dispose();
    _linkedinCtrl.dispose();
    _githubCtrl.dispose();
    _websiteCtrl.dispose();
    _targetRolesCtrl.dispose();
    _prefLocationsCtrl.dispose();
    _minSalaryCtrl.dispose();
    super.dispose();
  }

  void _syncControllersFromUser(UserModel? user) {
    if (user == null) return;
    _nameCtrl.text = user.name;
    _headlineCtrl.text = user.profile.headline;
    _locationCtrl.text = user.profile.location;
    _bioCtrl.text = user.profile.bio;
    _linkedinCtrl.text = user.profile.linkedin;
    _githubCtrl.text = user.profile.github;
    _websiteCtrl.text = user.profile.website;

    _targetRolesCtrl.text = user.preferences.targetRoles.join(', ');
    _prefLocationsCtrl.text = user.preferences.locations.join(', ');
    _minSalaryCtrl.text = user.preferences.minSalary?.toString() ?? '';
    _workplaceTypes = user.preferences.workplaceTypes.toSet();
    _currency = user.preferences.currency;
  }

  Future<void> _loadData() async {
    final auth = context.read<AuthProvider>();
    _syncControllersFromUser(auth.user);
    if (!auth.isAuthenticated) {
      if (mounted) setState(() => _loadingStats = false);
      return;
    }

    setState(() => _loadingStats = true);
    try {
      await auth.refreshUser();
      try {
        final latestQuota = await auth.apiService.getUsage();
        auth.updateQuota(latestQuota);
      } catch (_) {}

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
      _syncControllersFromUser(auth.user);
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

  Future<void> _saveProfile() async {
    setState(() => _savingProfile = true);
    try {
      await context.read<AuthProvider>().updateProfile(
            name: _nameCtrl.text.trim(),
            profile: UserProfile(
              headline: _headlineCtrl.text.trim(),
              location: _locationCtrl.text.trim(),
              bio: _bioCtrl.text.trim(),
              linkedin: _linkedinCtrl.text.trim(),
              github: _githubCtrl.text.trim(),
              website: _websiteCtrl.text.trim(),
            ),
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile details saved!')),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _savingProfile = false);
    }
  }

  Future<void> _savePreferences() async {
    final roles = _targetRolesCtrl.text
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    final locs = _prefLocationsCtrl.text
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    final salary = num.tryParse(_minSalaryCtrl.text.trim());

    setState(() => _savingPrefs = true);
    try {
      await context.read<AuthProvider>().updatePreferences(
            JobPreferences(
              targetRoles: roles,
              workplaceTypes: _workplaceTypes.toList(),
              locations: locs,
              minSalary: salary,
              currency: _currency,
              onboardingCompleted: true,
            ),
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Job preferences updated!')),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _savingPrefs = false);
    }
  }

  Future<void> _exportWorkspaceData() async {
    setState(() => _exportingData = true);
    try {
      final data =
          await context.read<AuthProvider>().apiService.exportMyData();
      final pretty = const JsonEncoder.withIndent('  ').convert(data);
      final dir = await getTemporaryDirectory();
      final file = File(
        '${dir.path}/resumind_workspace_export_${DateTime.now().millisecondsSinceEpoch}.json',
      );
      await file.writeAsString(pretty);
      await Share.shareXFiles(
        [XFile(file.path, mimeType: 'application/json')],
        subject: 'Resumind AI Workspace Data Export',
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not export workspace data: $e')),
      );
    } finally {
      if (mounted) setState(() => _exportingData = false);
    }
  }

  Future<void> _confirmDeleteAccount() async {
    final passCtrl = TextEditingController();
    String? dialogErr;
    bool deleting = false;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: AppColors.space900,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: AppColors.rose500.withValues(alpha: 0.45)),
          ),
          title: const Text(
            'Delete Account Permanently?',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'This permanently deletes your profile, saved resumes, tailored versions, cover letters, saved jobs, and ATS analyses. Enter your current password to confirm:',
                style: TextStyle(
                  color: AppColors.slate300,
                  fontSize: 12.8,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: passCtrl,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Current Password',
                  hintText: 'Enter your password',
                ),
              ),
              if (dialogErr != null) ...[
                const SizedBox(height: 8),
                Text(
                  dialogErr!,
                  style:
                      const TextStyle(color: AppColors.rose400, fontSize: 12),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: deleting ? null : () => Navigator.of(ctx).pop(),
              child: const Text(
                'Cancel',
                style: TextStyle(color: AppColors.slate400),
              ),
            ),
            ElevatedButton(
              onPressed: deleting
                  ? null
                  : () async {
                      final pw = passCtrl.text;
                      if (pw.isEmpty) {
                        setDialogState(
                          () => dialogErr = 'Password is required.',
                        );
                        return;
                      }
                      setDialogState(() {
                        deleting = true;
                        dialogErr = null;
                      });
                      try {
                        final nav = Navigator.of(context);
                        await context.read<AuthProvider>().deleteAccount(pw);
                        if (ctx.mounted) Navigator.of(ctx).pop();
                        nav.pushNamedAndRemoveUntil('/', (r) => false);
                      } on ApiException catch (e) {
                        setDialogState(() {
                          deleting = false;
                          dialogErr = e.message;
                        });
                      } catch (_) {
                        setDialogState(() {
                          deleting = false;
                          dialogErr = 'Failed to delete account.';
                        });
                      }
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.rose500,
              ),
              child: Text(
                deleting ? 'Deleting...' : 'Delete Permanently',
                style: const TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
    passCtrl.dispose();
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

    final memberSince =
        user?.createdAt != null && DateTime.tryParse(user!.createdAt!) != null
            ? DateFormat('MMMM yyyy')
                .format(DateTime.parse(user.createdAt!).toLocal())
            : 'Active Member';

    final resumeProgress = quota.resumesLimit > 0
        ? (quota.resumesUsed / quota.resumesLimit).clamp(0.0, 1.0)
        : 0.0;
    final analysisProgress = quota.analysesLimit > 0
        ? (quota.analysesUsed / quota.analysesLimit).clamp(0.0, 1.0)
        : 0.0;
    final coverProgress = quota.coverLettersLimit > 0
        ? (quota.coverLettersUsed / quota.coverLettersLimit).clamp(0.0, 1.0)
        : 0.0;
    final jobProgress = quota.jobSearchesLimit > 0
        ? (quota.jobSearchesUsed / quota.jobSearchesLimit).clamp(0.0, 1.0)
        : 0.0;

    return Scaffold(
      backgroundColor: AppColors.space950,
      appBar:
          const ResumindAppBar(currentRoute: '/account', showBackButton: true),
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
                  // Profile Banner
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
                                  colors: [
                                    AppColors.electric500,
                                    AppColors.electric700,
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(18),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.electric600
                                        .withValues(alpha: 0.4),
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
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 4,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 9,
                                          vertical: 3,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.space950,
                                          borderRadius:
                                              BorderRadius.circular(999),
                                          border: Border.all(
                                            color: Colors.white
                                                .withValues(alpha: 0.16),
                                          ),
                                        ),
                                        child: Text(
                                          '${user?.planLabel ?? 'Free'} Plan ($memberSince)',
                                          style: const TextStyle(
                                            color: AppColors.electric400,
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                      if (auth.isAdmin)
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 3,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColors.electric600
                                                .withValues(alpha: 0.2),
                                            borderRadius:
                                                BorderRadius.circular(999),
                                          ),
                                          child: const Text(
                                            'ADMIN',
                                            style: TextStyle(
                                              color: AppColors.electric400,
                                              fontSize: 10,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ),
                                    ],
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
                        Row(
                          children: [
                            Expanded(
                              child: SecondaryGlassBtn(
                                icon: LucideIcons.creditCard,
                                label: 'Plans & Pricing',
                                height: 46,
                                fullWidth: true,
                                onPressed: () =>
                                    Navigator.of(context).pushNamed('/pricing'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: SecondaryGlassBtn(
                                icon: LucideIcons.logOut,
                                label: 'Sign Out',
                                height: 46,
                                fullWidth: true,
                                accentColor: AppColors.rose400,
                                onPressed: _signOut,
                              ),
                            ),
                          ],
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

                  // Weekly Usage Limit Left Card (All 4 Quotas)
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
                            if (!quota.isAnyLimitReached)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.electric600
                                      .withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: AppColors.electric500
                                        .withValues(alpha: 0.45),
                                  ),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      LucideIcons.checkCircle2,
                                      size: 12,
                                      color: AppColors.electric400,
                                    ),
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
                        if (quota.isAnyLimitReached) ...[
                          const SizedBox(height: 10),
                          LiveCountdownPill(
                            resetAtIso: quota.resetAt,
                            prefix: 'Limit resets in:',
                            onExpired: _loadData,
                          ),
                        ],
                        const SizedBox(height: 16),
                        _QuotaProgressBlock(
                          title: 'Weekly Resume Builds',
                          leftLabel:
                              '${quota.resumesRemaining} / ${quota.resumesLimit} Left',
                          usedText: 'Used this week: ${quota.resumesUsed}',
                          remainingText:
                              'Remaining: ${quota.resumesRemaining} builds left',
                          progress: resumeProgress,
                          depleted: quota.isResumeLimitReached,
                        ),
                        const SizedBox(height: 14),
                        _QuotaProgressBlock(
                          title: 'Weekly AI ATS Analyses',
                          leftLabel:
                              '${quota.analysesRemaining} / ${quota.analysesLimit} Left',
                          usedText: 'Used this week: ${quota.analysesUsed}',
                          remainingText:
                              'Remaining: ${quota.analysesRemaining} analyses left',
                          progress: analysisProgress,
                          depleted: quota.isAnalysisLimitReached,
                        ),
                        const SizedBox(height: 14),
                        _QuotaProgressBlock(
                          title: 'Weekly AI Cover Letters',
                          leftLabel:
                              '${quota.coverLettersRemaining} / ${quota.coverLettersLimit} Left',
                          usedText: 'Used this week: ${quota.coverLettersUsed}',
                          remainingText:
                              'Remaining: ${quota.coverLettersRemaining} letters left',
                          progress: coverProgress,
                          depleted: quota.isCoverLetterLimitReached,
                        ),
                        const SizedBox(height: 14),
                        _QuotaProgressBlock(
                          title: 'Weekly Live Job Searches',
                          leftLabel:
                              '${quota.jobSearchesRemaining} / ${quota.jobSearchesLimit} Left',
                          usedText: 'Used this week: ${quota.jobSearchesUsed}',
                          remainingText:
                              'Remaining: ${quota.jobSearchesRemaining} searches left',
                          progress: jobProgress,
                          depleted: quota.isJobSearchLimitReached,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Editable Profile Section
                  GlassPanel(
                    fillColor: AppColors.space850,
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Profile Settings',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _nameCtrl,
                          decoration:
                              const InputDecoration(labelText: 'Full Name'),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _headlineCtrl,
                                decoration: const InputDecoration(
                                  labelText: 'Headline',
                                  hintText: 'Senior Mobile Engineer',
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TextField(
                                controller: _locationCtrl,
                                decoration: const InputDecoration(
                                  labelText: 'Location',
                                  hintText: 'City, Country',
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _bioCtrl,
                          maxLines: 3,
                          decoration: const InputDecoration(
                            labelText: 'Short Career Bio',
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _linkedinCtrl,
                          decoration: const InputDecoration(
                            labelText: 'LinkedIn URL',
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _githubCtrl,
                                decoration: const InputDecoration(
                                  labelText: 'GitHub URL',
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TextField(
                                controller: _websiteCtrl,
                                decoration: const InputDecoration(
                                  labelText: 'Portfolio / Website',
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Btn3D(
                          fullWidth: true,
                          height: 46,
                          isLoading: _savingProfile,
                          onPressed: _saveProfile,
                          child: const Text('Save Profile Changes'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Job Preferences Section
                  GlassPanel(
                    fillColor: AppColors.space850,
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Job Discovery Preferences',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _targetRolesCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Target Roles (comma-separated)',
                            hintText: 'Flutter Developer, Mobile Lead',
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _prefLocationsCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Preferred Locations (comma-separated)',
                            hintText: 'Remote, United States, Europe',
                          ),
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'Workplace Types',
                          style: TextStyle(
                            color: AppColors.slate300,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 8,
                          children: ['remote', 'hybrid', 'onsite'].map((mode) {
                            final selected = _workplaceTypes.contains(mode);
                            return FilterChip(
                              label: Text(
                                mode[0].toUpperCase() + mode.substring(1),
                              ),
                              selected: selected,
                              onSelected: (v) {
                                setState(() {
                                  if (v) {
                                    _workplaceTypes.add(mode);
                                  } else {
                                    _workplaceTypes.remove(mode);
                                  }
                                });
                              },
                              selectedColor: AppColors.electric600,
                              backgroundColor: AppColors.space900,
                              labelStyle: TextStyle(
                                color: selected
                                    ? Colors.white
                                    : AppColors.slate300,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              flex: 3,
                              child: TextField(
                                controller: _minSalaryCtrl,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  labelText: 'Minimum Salary',
                                  hintText: '80000',
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              flex: 2,
                              child: DropdownButtonFormField<String>(
                                initialValue: ['USD', 'EUR', 'GBP', 'PKR']
                                        .contains(_currency)
                                    ? _currency
                                    : 'USD',
                                isExpanded: true,
                                dropdownColor: AppColors.space900,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 13,
                                ),
                                decoration: const InputDecoration(
                                  labelText: 'Currency',
                                  contentPadding: EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 14,
                                  ),
                                ),
                                items: const ['USD', 'EUR', 'GBP', 'PKR']
                                    .map(
                                      (c) => DropdownMenuItem(
                                        value: c,
                                        child: Text(
                                          c,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (v) {
                                  if (v != null) setState(() => _currency = v);
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        SecondaryGlassBtn(
                          icon: LucideIcons.slidersHorizontal,
                          label: _savingPrefs
                              ? 'Saving Preferences...'
                              : 'Save Job Preferences',
                          height: 46,
                          fullWidth: true,
                          onPressed: _savingPrefs ? null : _savePreferences,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Legal & Data Control
                  GlassPanel(
                    fillColor: AppColors.space900,
                    borderColor: Colors.white.withValues(alpha: 0.12),
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(
                              LucideIcons.shieldCheck,
                              size: 18,
                              color: AppColors.electric400,
                            ),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Privacy, Legal & Data Control',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        const _GuaranteeRow(
                          'Uploaded PDF, DOCX, and TXT files are extracted directly on your device.',
                        ),
                        const _GuaranteeRow(
                          'Strict Truthfulness Protocol: zero fabricated experience or metrics.',
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: AppCardActionButton(
                                icon: LucideIcons.shield,
                                label: 'Privacy Policy',
                                onPressed: () =>
                                    Navigator.of(context).pushNamed('/privacy'),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: AppCardActionButton(
                                icon: LucideIcons.scale,
                                label: 'Terms of Service',
                                onPressed: () =>
                                    Navigator.of(context).pushNamed('/terms'),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        SecondaryGlassBtn(
                          icon: LucideIcons.download,
                          label: _exportingData
                              ? 'Exporting JSON...'
                              : 'Export My Data (JSON)',
                          height: 46,
                          fullWidth: true,
                          onPressed:
                              _exportingData ? null : _exportWorkspaceData,
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          height: 46,
                          child: OutlinedButton.icon(
                            onPressed: _confirmDeleteAccount,
                            icon: const Icon(LucideIcons.trash2, size: 16),
                            label: const Text('Delete Account Permanently'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.rose400,
                              side: BorderSide(
                                color:
                                    AppColors.rose500.withValues(alpha: 0.45),
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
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
            Flexible(
              child: Text(
                usedText,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style:
                    const TextStyle(color: AppColors.slate400, fontSize: 11.5),
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                remainingText,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.right,
                style: TextStyle(
                  color: depleted ? AppColors.amber400 : AppColors.slate300,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ],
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
            child: Icon(
              LucideIcons.check,
              size: 14,
              color: AppColors.electric400,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                color: AppColors.slate300,
                fontSize: 12.5,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
