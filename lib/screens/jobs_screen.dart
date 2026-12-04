import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config/app_icons.dart';
import '../config/theme.dart';
import '../models/job_model.dart';
import '../models/resume_model.dart';
import '../models/resume_version_model.dart';
import '../providers/auth_provider.dart';
import '../services/api_service.dart';
import '../widgets/glass_panel.dart';
import '../widgets/navbar_drawer.dart';
import '../widgets/resumind_bottom_nav.dart';
import '../widgets/weekly_limit_modal.dart';

class JobsScreen extends StatefulWidget {
  const JobsScreen({super.key});

  @override
  State<JobsScreen> createState() => _JobsScreenState();
}

class _JobsScreenState extends State<JobsScreen> {
  int _activeTab = 0; // 0 = Discover, 1 = Saved, 2 = Import / ATS Boards

  final _queryCtrl = TextEditingController();
  final _locationCtrl = TextEditingController();
  String _workplaceType = 'all';
  String _provider = 'all';

  List<JobModel> _liveJobs = [];
  List<JobModel> _savedJobs = [];
  List<ProviderStatus> _providerStatuses = [];
  List<ResumeModel> _resumes = [];
  List<JobBoardModel> _boards = [];

  bool _searching = false;
  bool _loadingSaved = false;
  bool _loadingBoards = false;
  String? _error;

  // Import URL fields
  final _importUrlCtrl = TextEditingController();
  final _importTitleCtrl = TextEditingController();
  final _importCompanyCtrl = TextEditingController();
  final _importLocationCtrl = TextEditingController();
  final _importDescCtrl = TextEditingController();
  String _importWorkplace = 'remote';
  bool _importingUrl = false;

  // Add ATS Board fields
  final _boardCompanyCtrl = TextEditingController();
  final _boardSlugCtrl = TextEditingController();
  final _boardCareersUrlCtrl = TextEditingController();
  String _boardProvider = 'greenhouse';
  bool _addingBoard = false;

  static const _workplaceOptions = [
    ('all', 'All'),
    ('remote', 'Remote'),
    ('hybrid', 'Hybrid'),
    ('onsite', 'On-site'),
  ];

  static const _providerOptions = [
    ('all', 'All Providers'),
    ('himalayas', 'Himalayas'),
    ('remoteok', 'RemoteOK'),
    ('jobicy', 'Jobicy'),
    ('arbeitnow', 'Arbeitnow'),
    ('greenhouse', 'Greenhouse'),
    ('lever', 'Lever'),
    ('ashby', 'Ashby'),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _initLoad());
  }

  @override
  void dispose() {
    _queryCtrl.dispose();
    _locationCtrl.dispose();
    _importUrlCtrl.dispose();
    _importTitleCtrl.dispose();
    _importCompanyCtrl.dispose();
    _importLocationCtrl.dispose();
    _importDescCtrl.dispose();
    _boardCompanyCtrl.dispose();
    _boardSlugCtrl.dispose();
    _boardCareersUrlCtrl.dispose();
    super.dispose();
  }

  Future<void> _initLoad() async {
    final auth = context.read<AuthProvider>();
    if (!auth.isAuthenticated) return;
    await Future.wait([
      _searchLiveJobs(initialLoad: true),
      _loadSavedJobs(),
      _loadResumes(),
      _loadBoards(),
    ]);
  }

  Future<void> _loadResumes() async {
    try {
      final list = await context.read<AuthProvider>().apiService.getResumes();
      if (!mounted) return;
      setState(() => _resumes = list);
    } catch (_) {}
  }

  Future<void> _loadSavedJobs() async {
    setState(() => _loadingSaved = true);
    try {
      final list =
          await context.read<AuthProvider>().apiService.getSavedJobs();
      if (!mounted) return;
      setState(() => _savedJobs = list);
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loadingSaved = false);
    }
  }

  Future<void> _loadBoards() async {
    setState(() => _loadingBoards = true);
    try {
      final list = await context.read<AuthProvider>().apiService.getJobBoards();
      if (!mounted) return;
      setState(() => _boards = list);
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loadingBoards = false);
    }
  }

  Future<void> _searchLiveJobs({bool initialLoad = false}) async {
    final auth = context.read<AuthProvider>();
    if (!initialLoad && auth.weeklyQuota.isJobSearchLimitReached) {
      showWeeklyLimitModal(
        context: context,
        limitType: 'jobSearch',
        quota: auth.weeklyQuota,
      );
      return;
    }

    setState(() {
      _searching = true;
      _error = null;
    });

    try {
      final result = await auth.apiService.searchJobs(
        query: _queryCtrl.text,
        location: _locationCtrl.text,
        workplaceType: _workplaceType,
        provider: _provider,
        limit: 20,
      );
      if (result.quota != null) auth.updateQuota(result.quota);
      if (!mounted) return;
      setState(() {
        _liveJobs = result.jobs;
        _providerStatuses = result.providerStatuses;
      });
    } on ApiException catch (e) {
      if (e.quota != null) auth.updateQuota(e.quota);
      if (!mounted) return;
      if (e.isWeeklyLimitReached) {
        showWeeklyLimitModal(
          context: context,
          limitType: e.limitType ?? 'jobSearch',
          quota: e.quota ?? auth.weeklyQuota,
        );
      } else {
        setState(() => _error = e.message);
      }
    } catch (_) {
      if (!mounted) return;
      setState(
        () => _error =
            'Unable to load live job listings right now. Pull down to retry.',
      );
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  Future<void> _toggleSaveJob(JobModel job) async {
    final api = context.read<AuthProvider>().apiService;
    final nextSaved = !job.isSaved;
    setState(() {
      _liveJobs = _liveJobs
          .map((j) => j.id == job.id ? j.copyWith(isSaved: nextSaved) : j)
          .toList();
      if (!nextSaved) {
        _savedJobs.removeWhere((j) => j.id == job.id);
      } else if (_savedJobs.every((j) => j.id != job.id)) {
        _savedJobs.insert(0, job.copyWith(isSaved: true));
      }
    });

    try {
      if (nextSaved) {
        await api.saveJob(job.id);
      } else {
        await api.unsaveJob(job.id);
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
      _loadSavedJobs();
    }
  }

  Future<void> _dismissJob(JobModel job) async {
    final api = context.read<AuthProvider>().apiService;
    setState(() {
      _liveJobs.removeWhere((j) => j.id == job.id);
      _savedJobs.removeWhere((j) => j.id == job.id);
    });
    try {
      await api.dismissJob(job.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Job hidden from your discovery feed.')),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  void _openJobDetail(JobModel job) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _JobDetailSheet(
        job: job,
        resumes: _resumes,
        onMatchUpdated: (updatedMatch) {
          setState(() {
            _liveJobs = _liveJobs
                .map((j) =>
                    j.id == job.id ? j.copyWith(matchResult: updatedMatch) : j)
                .toList();
            _savedJobs = _savedJobs
                .map((j) =>
                    j.id == job.id ? j.copyWith(matchResult: updatedMatch) : j)
                .toList();
          });
        },
        onOpenCoverLetter: () {
          Navigator.of(ctx).pop();
          _openCoverLetterForJob(job);
        },
      ),
    );
  }

  void _openCoverLetterForJob(JobModel job) {
    Navigator.of(context).pushNamed(
      '/cover-letter',
      arguments: {
        'jobId': job.id,
        'targetRole': job.title,
        'companyName': job.company,
        'jobDescription': job.descriptionText,
      },
    );
  }

  Future<void> _importExternalJob() async {
    final url = _importUrlCtrl.text.trim();
    if (url.isEmpty || !url.startsWith('http')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid http/https job URL.')),
      );
      return;
    }
    setState(() => _importingUrl = true);
    try {
      final job = await context.read<AuthProvider>().apiService.importJobUrl(
            url: url,
            title: _importTitleCtrl.text,
            company: _importCompanyCtrl.text,
            location: _importLocationCtrl.text,
            workplaceType: _importWorkplace,
            descriptionText: _importDescCtrl.text,
          );
      if (!mounted) return;
      setState(() {
        _savedJobs.insert(0, job.copyWith(isSaved: true));
        _importUrlCtrl.clear();
        _importTitleCtrl.clear();
        _importCompanyCtrl.clear();
        _importLocationCtrl.clear();
        _importDescCtrl.clear();
        _activeTab = 1;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Imported "${job.title}" to Saved Jobs!')),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _importingUrl = false);
    }
  }

  Future<void> _registerBoard() async {
    final company = _boardCompanyCtrl.text.trim();
    final slug = _boardSlugCtrl.text.trim();
    if (company.isEmpty || slug.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Company name and board identifier are required.'),
        ),
      );
      return;
    }
    setState(() => _addingBoard = true);
    try {
      final board = await context.read<AuthProvider>().apiService.addJobBoard(
            companyName: company,
            provider: _boardProvider,
            boardIdentifier: slug,
            careersPageUrl: _boardCareersUrlCtrl.text,
          );
      if (!mounted) return;
      setState(() {
        _boards.insert(0, board);
        _boardCompanyCtrl.clear();
        _boardSlugCtrl.clear();
        _boardCareersUrlCtrl.clear();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Added ${board.companyName} (${board.provider}) board!'),
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _addingBoard = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final quota = context.watch<AuthProvider>().weeklyQuota;

    return Scaffold(
      backgroundColor: AppColors.space950,
      appBar: const ResumindAppBar(currentRoute: '/jobs', showBackButton: true),
      endDrawer: const ResumindDrawer(currentRoute: '/jobs'),
      bottomNavigationBar: const ResumindBottomNav(currentRoute: '/jobs'),
      body: RefreshIndicator(
        color: AppColors.electric400,
        backgroundColor: AppColors.space900,
        onRefresh: () async {
          if (_activeTab == 0) {
            await _searchLiveJobs();
          } else if (_activeTab == 1) {
            await _loadSavedJobs();
          } else {
            await _loadBoards();
          }
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 36),
          children: [
            // Header Card
            GlassPanel(
              fillColor: AppColors.space850,
              padding: const EdgeInsets.all(16),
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
                          LucideIcons.briefcase,
                          size: 20,
                          color: AppColors.electric400,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Live Job Discovery & Match',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 19,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.3,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${quota.jobSearchesRemaining}/${quota.jobSearchesLimit} live searches left this week',
                              style: TextStyle(
                                color: quota.isJobSearchLimitReached
                                    ? AppColors.amber400
                                    : AppColors.slate400,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  // 3-Tab Switcher
                  Row(
                    children: [
                      Expanded(
                        child: _TabPill(
                          label: 'Discover (${_liveJobs.length})',
                          active: _activeTab == 0,
                          onTap: () => setState(() => _activeTab = 0),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: _TabPill(
                          label: 'Saved (${_savedJobs.length})',
                          active: _activeTab == 1,
                          onTap: () {
                            setState(() => _activeTab = 1);
                            _loadSavedJobs();
                          },
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: _TabPill(
                          label: 'Import / ATS',
                          active: _activeTab == 2,
                          onTap: () => setState(() => _activeTab = 2),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            if (_activeTab == 0) ..._buildDiscoverTab(),
            if (_activeTab == 1) ..._buildSavedTab(),
            if (_activeTab == 2) ..._buildImportTab(),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildDiscoverTab() {
    return [
      // Search & Filters Card
      GlassPanel(
        fillColor: AppColors.space850,
        padding: const EdgeInsets.all(14),
        borderRadius: 18,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _queryCtrl,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _searchLiveJobs(),
              decoration: const InputDecoration(
                hintText: 'Role, skill, or company (e.g. Flutter, Backend)',
                prefixIcon: Icon(
                  LucideIcons.search,
                  size: 18,
                  color: AppColors.electric400,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _locationCtrl,
                    decoration: const InputDecoration(
                      hintText: 'Location (optional)',
                      prefixIcon: Icon(
                        LucideIcons.mapPin,
                        size: 17,
                        color: AppColors.electric400,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _provider,
                    dropdownColor: AppColors.space900,
                    isExpanded: true,
                    style: const TextStyle(color: Colors.white, fontSize: 13),
                    decoration: const InputDecoration(
                      contentPadding:
                          EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                    ),
                    items: _providerOptions
                        .map(
                          (p) => DropdownMenuItem(
                            value: p.$1,
                            child: Text(
                              p.$2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _provider = v);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _workplaceOptions.map((opt) {
                  final active = _workplaceType == opt.$1;
                  return Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text(opt.$2),
                      selected: active,
                      onSelected: (_) =>
                          setState(() => _workplaceType = opt.$1),
                      selectedColor: AppColors.electric600,
                      backgroundColor: AppColors.space900,
                      side: BorderSide(
                        color: active
                            ? AppColors.electric400
                            : Colors.white.withValues(alpha: 0.14),
                      ),
                      labelStyle: TextStyle(
                        color: active ? Colors.white : AppColors.slate300,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 12),
            Btn3D(
              fullWidth: true,
              height: 46,
              isLoading: _searching,
              onPressed: () => _searchLiveJobs(),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(LucideIcons.search, size: 16),
                  SizedBox(width: 8),
                  Text('Search Live Jobs'),
                ],
              ),
            ),
            if (_providerStatuses.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: _providerStatuses.map((p) {
                  final ok = p.healthy;
                  return Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.space900,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: (ok ? AppColors.emerald400 : AppColors.amber400)
                            .withValues(alpha: 0.35),
                      ),
                    ),
                    child: Text(
                      '${p.label}: ${p.count}',
                      style: TextStyle(
                        color: ok ? AppColors.emerald400 : AppColors.amber400,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ],
        ),
      ),
      const SizedBox(height: 14),

      if (_error != null)
        Container(
          padding: const EdgeInsets.all(13),
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: AppColors.rose500.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.rose500.withValues(alpha: 0.4)),
          ),
          child: Text(
            _error!,
            style: const TextStyle(color: AppColors.rose400, fontSize: 12.8),
          ),
        ),

      if (_searching)
        const Padding(
          padding: EdgeInsets.all(36),
          child: Center(
            child: ResumindLoader(
              size: 54,
              label: 'Fetching live jobs from global feeds...',
            ),
          ),
        )
      else if (_liveJobs.isEmpty)
        AppEmptyStateCard(
          icon: LucideIcons.briefcase,
          title: 'No Matching Live Jobs Found',
          subtitle:
              'Try broadening your keyword, clearing location, or switching providers.',
          actionLabel: 'Refresh Live Feed',
          onAction: () => _searchLiveJobs(),
        )
      else
        ..._liveJobs.map((job) => _buildJobCard(job)),
    ];
  }

  List<Widget> _buildSavedTab() {
    if (_loadingSaved) {
      return const [
        Padding(
          padding: EdgeInsets.all(36),
          child: Center(
            child: ResumindLoader(size: 52, label: 'Loading saved jobs...'),
          ),
        ),
      ];
    }
    if (_savedJobs.isEmpty) {
      return [
        AppEmptyStateCard(
          icon: LucideIcons.bookmark,
          title: 'No Saved Jobs Yet',
          subtitle:
              'Bookmark live jobs from the Discover tab or import an external job URL.',
          actionLabel: 'Browse Live Jobs',
          onAction: () => setState(() => _activeTab = 0),
        ),
      ];
    }
    return _savedJobs.map((j) => _buildJobCard(j)).toList();
  }

  List<Widget> _buildImportTab() {
    return [
      // Import External URL Card
      GlassPanel(
        fillColor: AppColors.space850,
        padding: const EdgeInsets.all(16),
        borderRadius: 18,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(LucideIcons.link, size: 17, color: AppColors.electric400),
                SizedBox(width: 8),
                Text(
                  'Import External Job by URL',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            const Text(
              'Paste a public job posting URL to save, score against your resume, and tailor.',
              style: TextStyle(color: AppColors.slate400, fontSize: 12.2),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _importUrlCtrl,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(
                labelText: 'Job URL *',
                hintText: 'https://company.com/careers/role',
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _importTitleCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Role Title (optional)',
                      hintText: 'Senior Engineer',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _importCompanyCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Company (optional)',
                      hintText: 'Acme Corp',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _importLocationCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Location (optional)',
                      hintText: 'Remote / NYC',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _importWorkplace,
                    dropdownColor: AppColors.space900,
                    style: const TextStyle(color: Colors.white, fontSize: 13),
                    decoration: const InputDecoration(labelText: 'Work Mode'),
                    items: const [
                      DropdownMenuItem(value: 'remote', child: Text('Remote')),
                      DropdownMenuItem(value: 'hybrid', child: Text('Hybrid')),
                      DropdownMenuItem(value: 'onsite', child: Text('On-site')),
                    ],
                    onChanged: (v) {
                      if (v != null) setState(() => _importWorkplace = v);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _importDescCtrl,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Description Override (optional)',
                hintText: 'Paste key requirements if the page requires JS...',
              ),
            ),
            const SizedBox(height: 12),
            Btn3D(
              fullWidth: true,
              height: 46,
              isLoading: _importingUrl,
              onPressed: _importExternalJob,
              child: const Text('Import Job Posting'),
            ),
          ],
        ),
      ),
      const SizedBox(height: 16),

      // Add Company ATS Board Card
      GlassPanel(
        fillColor: AppColors.space850,
        padding: const EdgeInsets.all(16),
        borderRadius: 18,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(
                  LucideIcons.building2,
                  size: 17,
                  color: AppColors.electric400,
                ),
                SizedBox(width: 8),
                Text(
                  'Connect Company ATS Board',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            const Text(
              'Add public Greenhouse, Lever, or Ashby board identifiers to include in live searches.',
              style: TextStyle(color: AppColors.slate400, fontSize: 12.2),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _boardCompanyCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Company Name *',
                      hintText: 'Stripe',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _boardProvider,
                    dropdownColor: AppColors.space900,
                    style: const TextStyle(color: Colors.white, fontSize: 13),
                    decoration: const InputDecoration(labelText: 'ATS Provider'),
                    items: const [
                      DropdownMenuItem(
                        value: 'greenhouse',
                        child: Text('Greenhouse'),
                      ),
                      DropdownMenuItem(value: 'lever', child: Text('Lever')),
                      DropdownMenuItem(value: 'ashby', child: Text('Ashby')),
                    ],
                    onChanged: (v) {
                      if (v != null) setState(() => _boardProvider = v);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _boardSlugCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Board Slug / ID *',
                      hintText: 'stripe',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _boardCareersUrlCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Careers URL (optional)',
                      hintText: 'https://...',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SecondaryGlassBtn(
              icon: LucideIcons.plus,
              label: _addingBoard ? 'Adding Board...' : 'Register ATS Board',
              height: 46,
              fullWidth: true,
              onPressed: _addingBoard ? null : _registerBoard,
            ),
            if (_loadingBoards)
              const Padding(
                padding: EdgeInsets.all(16),
                child: Center(child: ResumindLoader(size: 36)),
              )
            else if (_boards.isNotEmpty) ...[
              const SizedBox(height: 14),
              const Text(
                'REGISTERED ATS BOARDS',
                style: TextStyle(
                  color: AppColors.slate400,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.1,
                ),
              ),
              const SizedBox(height: 8),
              ..._boards.map(
                (b) => Container(
                  margin: const EdgeInsets.only(bottom: 7),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppColors.space900,
                    borderRadius: BorderRadius.circular(12),
                    border:
                        Border.all(color: Colors.white.withValues(alpha: 0.08)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${b.companyName} (${b.boardIdentifier})',
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.electric600.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          b.provider.toUpperCase(),
                          style: const TextStyle(
                            color: AppColors.electric400,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    ];
  }

  Widget _buildJobCard(JobModel job) {
    final match = job.matchResult;
    final salary = job.formattedSalary;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GlassPanel(
        fillColor: AppColors.space850,
        padding: const EdgeInsets.all(15),
        borderRadius: 18,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        job.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                          height: 1.25,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        job.company,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.electric400,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                IconButton(
                  tooltip: job.isSaved ? 'Remove Bookmark' : 'Save Job',
                  onPressed: () => _toggleSaveJob(job),
                  icon: Icon(
                    job.isSaved
                        ? LucideIcons.bookmarkCheck
                        : LucideIcons.bookmark,
                    color: job.isSaved
                        ? AppColors.electric400
                        : AppColors.slate400,
                    size: 20,
                  ),
                ),
                IconButton(
                  tooltip: 'Dismiss Job',
                  onPressed: () => _dismissJob(job),
                  icon: const Icon(
                    LucideIcons.x,
                    color: AppColors.slate500,
                    size: 18,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                _JobBadge(
                  text: job.providerLabel,
                  color: AppColors.electric400,
                ),
                _JobBadge(
                  text: job.workplaceLabel,
                  color: AppColors.emerald400,
                ),
                if (job.location.isNotEmpty)
                  _JobBadge(
                    text: job.location,
                    color: AppColors.slate300,
                  ),
                if (salary != null)
                  _JobBadge(
                    text: salary,
                    color: AppColors.amber400,
                  ),
                if (match != null)
                  _JobBadge(
                    text: '${match.overallMatchScore}% Match',
                    color: match.overallMatchScore >= 75
                        ? AppColors.emerald400
                        : AppColors.electric400,
                  ),
              ],
            ),
            if (job.requiredSkills.isNotEmpty) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: job.requiredSkills
                    .take(4)
                    .map(
                      (s) => Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.space900,
                          borderRadius: BorderRadius.circular(7),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.10),
                          ),
                        ),
                        child: Text(
                          s,
                          style: const TextStyle(
                            color: AppColors.slate300,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ],
            if (job.descriptionText.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                job.descriptionText,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.slate300,
                  fontSize: 12.5,
                  height: 1.45,
                ),
              ),
            ],
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: AppCardActionButton(
                    icon: LucideIcons.sparkles,
                    label: 'Match, Tailor & Details',
                    primary: true,
                    onPressed: () => _openJobDetail(job),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: AppCardActionButton(
                    icon: LucideIcons.feather,
                    label: 'Cover Letter',
                    onPressed: () => _openCoverLetterForJob(job),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _JobDetailSheet extends StatefulWidget {
  final JobModel job;
  final List<ResumeModel> resumes;
  final ValueChanged<JobMatchResult> onMatchUpdated;
  final VoidCallback onOpenCoverLetter;

  const _JobDetailSheet({
    required this.job,
    required this.resumes,
    required this.onMatchUpdated,
    required this.onOpenCoverLetter,
  });

  @override
  State<_JobDetailSheet> createState() => _JobDetailSheetState();
}

class _JobDetailSheetState extends State<_JobDetailSheet> {
  String? _selectedResumeId;
  JobMatchResult? _matchResult;
  ResumeVersionModel? _tailoredVersion;
  bool _matching = false;
  bool _tailoring = false;
  String? _sheetError;

  @override
  void initState() {
    super.initState();
    _matchResult = widget.job.matchResult;
    if (widget.resumes.isNotEmpty) {
      _selectedResumeId = widget.resumes.first.id;
    }
  }

  Future<void> _runMatch() async {
    if (_selectedResumeId == null || _selectedResumeId!.isEmpty) {
      setState(
        () => _sheetError = 'Please create and save a resume in Builder first.',
      );
      return;
    }
    setState(() {
      _matching = true;
      _sheetError = null;
    });
    try {
      final result = await context.read<AuthProvider>().apiService.matchJob(
            jobId: widget.job.id,
            jobData: widget.job,
            resumeId: _selectedResumeId,
          );
      if (!mounted) return;
      setState(() => _matchResult = result);
      widget.onMatchUpdated(result);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _sheetError = e.message);
    } finally {
      if (mounted) setState(() => _matching = false);
    }
  }

  Future<void> _tailorResume() async {
    if (_selectedResumeId == null || _selectedResumeId!.isEmpty) {
      setState(
        () => _sheetError = 'Please select a saved resume to tailor.',
      );
      return;
    }
    setState(() {
      _tailoring = true;
      _sheetError = null;
    });
    try {
      final version =
          await context.read<AuthProvider>().apiService.tailorResumeForJob(
                resumeId: _selectedResumeId!,
                jobId: widget.job.id,
                jobData: widget.job,
              );
      if (!mounted) return;
      setState(() => _tailoredVersion = version);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _sheetError = e.message);
    } finally {
      if (mounted) setState(() => _tailoring = false);
    }
  }

  Future<void> _launchApply() async {
    final url = widget.job.applicationUrl.isNotEmpty
        ? widget.job.applicationUrl
        : widget.job.sourceListingUrl;
    final uri = Uri.tryParse(url);
    if (uri == null || !(uri.scheme == 'http' || uri.scheme == 'https')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('External application link unavailable.')),
      );
      return;
    }
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.90,
      ),
      decoration: BoxDecoration(
        color: AppColors.space950,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(
          top: BorderSide(color: AppColors.electric500.withValues(alpha: 0.35)),
        ),
      ),
      child: Column(
        children: [
          Container(
            margin: const EdgeInsets.only(top: 10),
            width: 44,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(999),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 12, 10),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.job.title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${widget.job.company} • ${widget.job.workplaceLabel}',
                        style: const TextStyle(
                          color: AppColors.electric400,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(LucideIcons.x, color: AppColors.slate400),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: Colors.white.withValues(alpha: 0.08)),
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(18, 14, 18, 24 + bottom),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Btn3D(
                          height: 46,
                          fullWidth: true,
                          onPressed: _launchApply,
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(LucideIcons.externalLink, size: 15),
                              SizedBox(width: 7),
                              Flexible(
                                child: Text(
                                  'Apply on Original Site',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      SecondaryGlassBtn(
                        icon: LucideIcons.feather,
                        label: 'Cover Letter',
                        height: 46,
                        onPressed: widget.onOpenCoverLetter,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Resume Match & Tailoring Panel
                  GlassPanel(
                    fillColor: AppColors.space850,
                    padding: const EdgeInsets.all(15),
                    borderRadius: 18,
                    borderColor: AppColors.electric500.withValues(alpha: 0.28),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Explainable AI Match & Resume Tailoring',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 10),
                        if (widget.resumes.isEmpty)
                          const Text(
                            'Create a saved resume in Builder to calculate your match score or create a tailored version.',
                            style: TextStyle(
                              color: AppColors.slate400,
                              fontSize: 12.5,
                            ),
                          )
                        else ...[
                          DropdownButtonFormField<String>(
                            initialValue: _selectedResumeId,
                            dropdownColor: AppColors.space900,
                            isExpanded: true,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                            ),
                            decoration: const InputDecoration(
                              labelText: 'Compare With Saved Resume',
                            ),
                            items: widget.resumes
                                .where((r) => r.id != null)
                                .map(
                                  (r) => DropdownMenuItem(
                                    value: r.id,
                                    child: Text(
                                      r.title,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (v) =>
                                setState(() => _selectedResumeId = v),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: AppCardActionButton(
                                  icon: LucideIcons.gauge,
                                  label: 'Analyze Match Score',
                                  primary: true,
                                  isLoading: _matching,
                                  onPressed: _runMatch,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: AppCardActionButton(
                                  icon: LucideIcons.wand2,
                                  label: 'Tailor Resume for Job',
                                  isLoading: _tailoring,
                                  onPressed: _tailorResume,
                                ),
                              ),
                            ],
                          ),
                        ],
                        if (_sheetError != null) ...[
                          const SizedBox(height: 10),
                          Text(
                            _sheetError!,
                            style: const TextStyle(
                              color: AppColors.rose400,
                              fontSize: 12.2,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),

                  if (_matchResult != null) ...[
                    const SizedBox(height: 14),
                    _buildMatchReport(_matchResult!),
                  ],

                  if (_tailoredVersion != null) ...[
                    const SizedBox(height: 14),
                    _buildTailoredBanner(_tailoredVersion!),
                  ],

                  const SizedBox(height: 18),
                  const Text(
                    'Full Job Description',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  GlassPanel(
                    fillColor: AppColors.space900,
                    padding: const EdgeInsets.all(14),
                    borderRadius: 16,
                    child: SelectableText(
                      widget.job.descriptionText.isEmpty
                          ? 'No extended description provided by the listing feed. Tap "Apply on Original Site" to read the full posting.'
                          : widget.job.descriptionText,
                      style: const TextStyle(
                        color: AppColors.slate200,
                        fontSize: 13,
                        height: 1.55,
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

  Widget _buildMatchReport(JobMatchResult m) {
    final scoreColor = m.overallMatchScore >= 75
        ? AppColors.emerald400
        : (m.overallMatchScore >= 50
            ? AppColors.electric400
            : AppColors.amber400);

    Color statusColor(String status) {
      final s = status.toLowerCase();
      if (s == 'supported') return AppColors.emerald400;
      if (s.contains('partial')) return AppColors.amber400;
      if (s.contains('not applicable')) return AppColors.slate400;
      return AppColors.rose400;
    }

    return GlassPanel(
      fillColor: AppColors.space850,
      padding: const EdgeInsets.all(16),
      borderRadius: 18,
      borderColor: scoreColor.withValues(alpha: 0.4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SizedBox(
                width: 68,
                height: 68,
                child: CustomPaint(
                  painter: _RingPainter(
                    progress: m.overallMatchScore / 100.0,
                    color: scoreColor,
                  ),
                  child: Center(
                    child: Text(
                      '${m.overallMatchScore}%',
                      style: TextStyle(
                        color: scoreColor,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'EXPLAINABLE AI MATCH SCORE',
                      style: TextStyle(
                        color: AppColors.electric400,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.1,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      m.summary.isEmpty
                          ? 'Weighted 6-factor match evaluation against this job.'
                          : m.summary,
                      style: const TextStyle(
                        color: AppColors.slate200,
                        fontSize: 12.5,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ...m.breakdown.map((b) {
            final c = statusColor(b.status);
            final ratio = b.ratio.toDouble().clamp(0.0, 1.0);
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${b.label} (${b.weight}%)',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12.2,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: c.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          b.status,
                          style: TextStyle(
                            color: c,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: ratio,
                      minHeight: 6,
                      backgroundColor: AppColors.space950,
                      valueColor: AlwaysStoppedAnimation<Color>(c),
                    ),
                  ),
                  if (b.explanation.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      b.explanation,
                      style: const TextStyle(
                        color: AppColors.slate400,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ],
              ),
            );
          }),
          if (m.matchedSkills.isNotEmpty) ...[
            const SizedBox(height: 6),
            const Text(
              'Matched Skills',
              style: TextStyle(
                color: AppColors.emerald400,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: m.matchedSkills
                  .map(
                    (s) => _JobBadge(text: s, color: AppColors.emerald400),
                  )
                  .toList(),
            ),
          ],
          if (m.missingSkills.isNotEmpty) ...[
            const SizedBox(height: 10),
            const Text(
              'Missing / Gap Skills',
              style: TextStyle(
                color: AppColors.rose400,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: m.missingSkills
                  .map(
                    (s) => _JobBadge(text: s, color: AppColors.rose400),
                  )
                  .toList(),
            ),
          ],
          if (m.recommendations.isNotEmpty) ...[
            const SizedBox(height: 10),
            const Text(
              'Recommendations',
              style: TextStyle(
                color: AppColors.electric400,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 5),
            ...m.recommendations.map(
              (r) => Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  '• $r',
                  style: const TextStyle(
                    color: AppColors.slate300,
                    fontSize: 12,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTailoredBanner(ResumeVersionModel v) {
    return GlassPanel(
      fillColor: AppColors.space850,
      padding: const EdgeInsets.all(15),
      borderRadius: 18,
      borderColor: AppColors.emerald400.withValues(alpha: 0.45),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                LucideIcons.checkCircle2,
                size: 18,
                color: AppColors.emerald400,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Tailored Version Created: ${v.title}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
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
                    'Truthfulness & Review Notes',
                    style: TextStyle(
                      color: AppColors.amber400,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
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
          const SizedBox(height: 12),
          SecondaryGlassBtn(
            icon: LucideIcons.layers,
            label: 'Open in Tailored Versions',
            height: 44,
            fullWidth: true,
            onPressed: () {
              Navigator.of(context).pop();
              Navigator.of(context).pushNamed('/resumes', arguments: 1);
            },
          ),
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double progress;
  final Color color;

  _RingPainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width / 2) - 5;
    final bgPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.10)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6;
    final fgPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, bgPaint);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * progress.clamp(0.0, 1.0),
      false,
      fgPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) =>
      old.progress != progress || old.color != color;
}

class _TabPill extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _TabPill({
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
        padding: const EdgeInsets.symmetric(horizontal: 6),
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
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _JobBadge extends StatelessWidget {
  final String text;
  final Color color;

  const _JobBadge({required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
