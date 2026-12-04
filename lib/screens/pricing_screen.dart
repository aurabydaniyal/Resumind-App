import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config/app_icons.dart';
import '../config/theme.dart';
import '../models/saas_models.dart';
import '../providers/auth_provider.dart';
import '../services/api_service.dart';
import '../widgets/glass_panel.dart';
import '../widgets/navbar_drawer.dart';

class PricingScreen extends StatefulWidget {
  const PricingScreen({super.key});

  @override
  State<PricingScreen> createState() => _PricingScreenState();
}

class _PricingScreenState extends State<PricingScreen> {
  List<PlanModel> _plans = [];
  bool _billingEnabled = false;
  bool _loading = true;
  String? _error;
  String? _checkingOutSlug;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadPlans());
  }

  Future<void> _loadPlans() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final api = context.read<AuthProvider>().apiService;
      final res = await api.getPlans();
      if (!mounted) return;
      setState(() {
        _plans = res.plans;
        _billingEnabled = res.billingEnabled;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(
        () => _error = 'Unable to load plans right now. Pull down to retry.',
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _selectPlan(PlanModel plan) async {
    final auth = context.read<AuthProvider>();
    if (!auth.isAuthenticated) {
      Navigator.of(context).pushNamed('/register');
      return;
    }
    if (!_billingEnabled) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Online checkout will activate once billing is configured.',
          ),
        ),
      );
      return;
    }

    setState(() => _checkingOutSlug = plan.slug);
    try {
      final res = await auth.apiService.startCheckout(plan.slug);
      if (!mounted) return;
      if (res.checkoutUrl != null && res.checkoutUrl!.isNotEmpty) {
        final uri = Uri.tryParse(res.checkoutUrl!);
        if (uri != null) {
          await launchUrl(uri, mode: LaunchMode.externalApplication);
          return;
        }
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res.message)),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _checkingOutSlug = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentSlug =
        (context.watch<AuthProvider>().user?.planSlug ?? 'free').toLowerCase();

    return Scaffold(
      backgroundColor: AppColors.space950,
      appBar:
          const ResumindAppBar(currentRoute: '/pricing', showBackButton: true),
      endDrawer: const ResumindDrawer(currentRoute: '/pricing'),
      body: RefreshIndicator(
        color: AppColors.electric400,
        backgroundColor: AppColors.space900,
        onRefresh: _loadPlans,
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
                          LucideIcons.crown,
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
                              'Plans & Weekly Quotas',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Live entitlements synced directly from Resumind AI servers.',
                              style: TextStyle(
                                color: AppColors.slate400,
                                fontSize: 12.2,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (!_loading && !_billingEnabled) ...[
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(11),
                      decoration: BoxDecoration(
                        color: AppColors.electric600.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppColors.electric400.withValues(alpha: 0.35),
                        ),
                      ),
                      child: const Text(
                        'Online checkout will activate once billing is configured. Weekly quotas below reflect active server limits.',
                        style: TextStyle(
                          color: AppColors.electric400,
                          fontSize: 12,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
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
                  child: ResumindLoader(size: 52, label: 'Loading plans...'),
                ),
              )
            else
              ..._plans.map((p) {
                final isCurrent = p.slug.toLowerCase() == currentSlug;
                final ent = p.entitlements;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: GlassPanel(
                    fillColor: AppColors.space850,
                    padding: const EdgeInsets.all(18),
                    borderRadius: 20,
                    glowColor: p.highlighted ? AppColors.electric500 : null,
                    borderColor: p.highlighted
                        ? AppColors.electric400.withValues(alpha: 0.5)
                        : Colors.white.withValues(alpha: 0.12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                p.name,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            if (isCurrent)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 3.5,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.emerald500
                                      .withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: AppColors.emerald400
                                        .withValues(alpha: 0.45),
                                  ),
                                ),
                                child: const Text(
                                  'CURRENT PLAN',
                                  style: TextStyle(
                                    color: AppColors.emerald400,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        if (p.tagline.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            p.tagline,
                            style: const TextStyle(
                              color: AppColors.slate400,
                              fontSize: 12.5,
                            ),
                          ),
                        ],
                        const SizedBox(height: 10),
                        Text(
                          p.priceMonthly == 0
                              ? 'Free'
                              : '\$${p.priceMonthly}/mo',
                          style: const TextStyle(
                            color: AppColors.electric400,
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _QuotaChip('${ent.resumesPerWeek} Resumes / wk'),
                            _QuotaChip('${ent.analysesPerWeek} Analyses / wk'),
                            _QuotaChip(
                              '${ent.coverLettersPerWeek} Cover Letters / wk',
                            ),
                            _QuotaChip(
                              '${ent.jobSearchesPerWeek} Job Searches / wk',
                            ),
                          ],
                        ),
                        if (p.features.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          ...p.features.map(
                            (f) => Padding(
                              padding: const EdgeInsets.only(bottom: 5),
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
                                      f,
                                      style: const TextStyle(
                                        color: AppColors.slate300,
                                        fontSize: 12.5,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 14),
                        if (p.highlighted)
                          Btn3D(
                            fullWidth: true,
                            height: 46,
                            isLoading: _checkingOutSlug == p.slug,
                            onPressed:
                                isCurrent ? null : () => _selectPlan(p),
                            child: Text(
                              isCurrent
                                  ? 'Active Plan'
                                  : (_billingEnabled
                                      ? 'Upgrade to ${p.name}'
                                      : 'Billing Coming Soon'),
                            ),
                          )
                        else
                          SecondaryGlassBtn(
                            label: isCurrent
                                ? 'Active Plan'
                                : (_billingEnabled
                                    ? 'Choose ${p.name}'
                                    : 'Billing Coming Soon'),
                            height: 46,
                            fullWidth: true,
                            onPressed:
                                isCurrent ? null : () => _selectPlan(p),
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

class _QuotaChip extends StatelessWidget {
  final String label;
  const _QuotaChip(this.label);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.space900,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: AppColors.slate200,
          fontSize: 11.2,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
