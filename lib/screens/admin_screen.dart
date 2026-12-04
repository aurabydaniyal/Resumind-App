import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/app_icons.dart';
import '../config/theme.dart';
import '../models/job_model.dart';
import '../models/saas_models.dart';
import '../providers/auth_provider.dart';
import '../services/api_service.dart';
import '../widgets/glass_panel.dart';
import '../widgets/navbar_drawer.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  int _tab = 0; // 0 = Overview, 1 = Users, 2 = Providers, 3 = Audit Logs
  AdminOverview _overview = const AdminOverview();
  List<AdminUserItem> _users = [];
  List<AdminProviderItem> _providers = [];
  List<ProviderStatus> _health = [];
  List<AdminAuditEvent> _auditEvents = [];

  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadAll());
  }

  Future<void> _loadAll() async {
    final auth = context.read<AuthProvider>();
    if (!auth.isAuthenticated || !auth.isAdmin) {
      if (mounted) setState(() => _loading = false);
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final api = auth.apiService;
      final res = await Future.wait([
        api.getAdminOverview().catchError((_) => const AdminOverview()),
        api.getAdminUsers().catchError((_) => <AdminUserItem>[]),
        api.getAdminProviders().catchError((_) => <AdminProviderItem>[]),
        api.getAdminProviderHealth().catchError((_) => <ProviderStatus>[]),
        api.getAdminAuditEvents().catchError((_) => <AdminAuditEvent>[]),
      ]);
      if (!mounted) return;
      setState(() {
        _overview = res[0] as AdminOverview;
        _users = res[1] as List<AdminUserItem>;
        _providers = res[2] as List<AdminProviderItem>;
        _health = res[3] as List<ProviderStatus>;
        _auditEvents = res[4] as List<AdminAuditEvent>;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _updateUser(
    AdminUserItem u, {
    String? status,
    String? planSlug,
  }) async {
    try {
      final updated =
          await context.read<AuthProvider>().apiService.updateAdminUserStatus(
                u.id,
                accountStatus: status,
                planSlug: planSlug,
              );
      if (!mounted) return;
      setState(() {
        _users = _users.map((x) => x.id == u.id ? updated : x).toList();
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _toggleProvider(AdminProviderItem p, bool enabled) async {
    try {
      final updated =
          await context.read<AuthProvider>().apiService.updateAdminProvider(
                p.id,
                enabled: enabled,
              );
      if (!mounted) return;
      setState(() {
        _providers =
            _providers.map((x) => x.id == p.id ? updated : x).toList();
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    if (!auth.isAdmin) {
      return Scaffold(
        backgroundColor: AppColors.space950,
        appBar:
            const ResumindAppBar(currentRoute: '/admin', showBackButton: true),
        endDrawer: const ResumindDrawer(currentRoute: '/admin'),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: AppEmptyStateCard(
              icon: LucideIcons.lock,
              title: 'Admin Access Required',
              subtitle:
                  'This console is restricted to authorized administrators.',
              actionLabel: 'Return to Dashboard',
              onAction: () => Navigator.of(context)
                  .pushNamedAndRemoveUntil('/dashboard', (r) => false),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.space950,
      appBar:
          const ResumindAppBar(currentRoute: '/admin', showBackButton: true),
      endDrawer: const ResumindDrawer(currentRoute: '/admin'),
      body: RefreshIndicator(
        color: AppColors.electric400,
        backgroundColor: AppColors.space900,
        onRefresh: _loadAll,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 36),
          children: [
            GlassPanel(
              fillColor: AppColors.space850,
              padding: const EdgeInsets.all(16),
              borderRadius: 20,
              glowColor: AppColors.electric600,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(
                        LucideIcons.userCog,
                        size: 20,
                        color: AppColors.electric400,
                      ),
                      SizedBox(width: 8),
                      Text(
                        'Admin Console',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _AdminTabChip(
                          label: 'Overview',
                          active: _tab == 0,
                          onTap: () => setState(() => _tab = 0),
                        ),
                        const SizedBox(width: 6),
                        _AdminTabChip(
                          label: 'Users (${_users.length})',
                          active: _tab == 1,
                          onTap: () => setState(() => _tab = 1),
                        ),
                        const SizedBox(width: 6),
                        _AdminTabChip(
                          label: 'Job Providers (${_providers.length})',
                          active: _tab == 2,
                          onTap: () => setState(() => _tab = 2),
                        ),
                        const SizedBox(width: 6),
                        _AdminTabChip(
                          label: 'Audit Logs (${_auditEvents.length})',
                          active: _tab == 3,
                          onTap: () => setState(() => _tab = 3),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  _error!,
                  style: const TextStyle(color: AppColors.rose400),
                ),
              ),
            if (_loading)
              const Padding(
                padding: EdgeInsets.all(36),
                child: Center(
                  child: ResumindLoader(
                    size: 52,
                    label: 'Loading admin telemetry...',
                  ),
                ),
              )
            else if (_tab == 0)
              ..._buildOverview()
            else if (_tab == 1)
              ..._buildUsers()
            else if (_tab == 2)
              ..._buildProviders()
            else
              ..._buildAuditLogs(),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildOverview() {
    final metrics = [
      ('Total Users', '${_overview.totalUsers}', LucideIcons.user),
      ('Active Users', '${_overview.activeUsers}', LucideIcons.userCheck),
      ('Total Resumes', '${_overview.totalResumes}', LucideIcons.files),
      ('ATS Analyses', '${_overview.totalAnalyses}', LucideIcons.fileSearch),
      ('Cover Letters', '${_overview.totalCoverLetters}', LucideIcons.feather),
      ('Saved Jobs', '${_overview.totalSavedJobs}', LucideIcons.briefcase),
    ];

    return [
      Wrap(
        spacing: 10,
        runSpacing: 10,
        children: metrics
            .map(
              (m) => SizedBox(
                width: 162,
                child: GlassPanel(
                  fillColor: AppColors.space850,
                  padding: const EdgeInsets.all(14),
                  borderRadius: 16,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(m.$3, size: 17, color: AppColors.electric400),
                      const SizedBox(height: 8),
                      Text(
                        m.$2,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        m.$1,
                        style: const TextStyle(
                          color: AppColors.slate400,
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            )
            .toList(),
      ),
    ];
  }

  List<Widget> _buildUsers() {
    if (_users.isEmpty) {
      return const [
        Text(
          'No user records returned.',
          style: TextStyle(color: AppColors.slate400),
        ),
      ];
    }
    return _users.map((u) {
      final suspended = u.accountStatus.toLowerCase() == 'suspended';
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: GlassPanel(
          fillColor: AppColors.space850,
          padding: const EdgeInsets.all(14),
          borderRadius: 16,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          u.name,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          u.email,
                          style: const TextStyle(
                            color: AppColors.slate400,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    u.role.toUpperCase(),
                    style: const TextStyle(
                      color: AppColors.electric400,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: ['free', 'pro', 'premium']
                              .contains(u.planSlug.toLowerCase())
                          ? u.planSlug.toLowerCase()
                          : 'free',
                      dropdownColor: AppColors.space900,
                      style: const TextStyle(color: Colors.white, fontSize: 12),
                      decoration: const InputDecoration(
                        labelText: 'Plan',
                        contentPadding:
                            EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      ),
                      items: const ['free', 'pro', 'premium']
                          .map(
                            (p) => DropdownMenuItem(
                              value: p,
                              child: Text(p.toUpperCase()),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null && v != u.planSlug) {
                          _updateUser(u, planSlug: v);
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: AppCardActionButton(
                      icon: suspended ? LucideIcons.check : LucideIcons.ban,
                      label: suspended ? 'Activate' : 'Suspend',
                      primary: suspended,
                      onPressed: () => _updateUser(
                        u,
                        status: suspended ? 'active' : 'suspended',
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    }).toList();
  }

  List<Widget> _buildProviders() {
    return [
      ..._providers.map(
        (p) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: GlassPanel(
            fillColor: AppColors.space850,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            borderRadius: 16,
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        p.name,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        'Status: ${p.status}',
                        style: const TextStyle(
                          color: AppColors.slate400,
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),
                ),
                Switch(
                  value: p.enabled,
                  activeThumbColor: AppColors.electric400,
                  onChanged: (v) => _toggleProvider(p, v),
                ),
              ],
            ),
          ),
        ),
      ),
      if (_health.isNotEmpty) ...[
        const SizedBox(height: 10),
        const Text(
          'LIVE PROVIDER HEALTH',
          style: TextStyle(
            color: AppColors.slate400,
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.0,
          ),
        ),
        const SizedBox(height: 8),
        ..._health.map(
          (h) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: GlassPanel(
              fillColor: AppColors.space900,
              padding: const EdgeInsets.all(12),
              borderRadius: 14,
              child: Row(
                children: [
                  Icon(
                    h.healthy
                        ? LucideIcons.checkCircle2
                        : LucideIcons.alertTriangle,
                    size: 16,
                    color:
                        h.healthy ? AppColors.emerald400 : AppColors.amber400,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      h.label,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    h.message.isEmpty ? (h.healthy ? 'OK' : 'Issue') : h.message,
                    style: const TextStyle(
                      color: AppColors.slate400,
                      fontSize: 11.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    ];
  }

  List<Widget> _buildAuditLogs() {
    if (_auditEvents.isEmpty) {
      return const [
        Text(
          'No audit events recorded.',
          style: TextStyle(color: AppColors.slate400),
        ),
      ];
    }
    return _auditEvents.map((e) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: GlassPanel(
          fillColor: AppColors.space850,
          padding: const EdgeInsets.all(14),
          borderRadius: 16,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                e.action,
                style: const TextStyle(
                  color: AppColors.electric400,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (e.actorEmail.isNotEmpty) ...[
                const SizedBox(height: 3),
                Text(
                  'Actor: ${e.actorEmail}',
                  style: const TextStyle(
                    color: AppColors.slate300,
                    fontSize: 12,
                  ),
                ),
              ],
              if (e.details.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  e.details,
                  style: const TextStyle(
                    color: AppColors.slate400,
                    fontSize: 12,
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    }).toList();
  }
}

class _AdminTabChip extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _AdminTabChip({
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: active,
      onSelected: (_) => onTap(),
      selectedColor: AppColors.electric600,
      backgroundColor: AppColors.space900,
      labelStyle: TextStyle(
        color: active ? Colors.white : AppColors.slate300,
        fontSize: 12,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}
