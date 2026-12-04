import 'package:flutter/material.dart';
import '../config/app_icons.dart';
import 'package:provider/provider.dart';

import '../config/theme.dart';
import '../providers/auth_provider.dart';
import 'glass_panel.dart';

/// Square outlined icon button used across the app bar & drawer.
class _BarIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final double size;

  const _BarIconButton({
    required this.icon,
    required this.onTap,
    this.size = 38,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: AppColors.space900,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
        ),
        child: Icon(icon, color: Colors.white, size: 18),
      ),
    );
  }
}

class ResumindAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String? currentRoute;
  final bool showBackButton;
  final List<Widget>? extraActions;

  const ResumindAppBar({
    super.key,
    this.currentRoute,
    this.showBackButton = false,
    this.extraActions,
  });

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.space950,
        border: Border(
          bottom: BorderSide(color: Colors.white.withValues(alpha: 0.09)),
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          child: Row(
            children: [
              if (showBackButton && Navigator.of(context).canPop()) ...[
                _BarIconButton(
                  icon: LucideIcons.arrowLeft,
                  size: 36,
                  onTap: () => Navigator.of(context).pop(),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: ResumindBrandLogo(
                    iconSize: 34,
                    fontSize: 17,
                    onTap: () {
                      final isAuth =
                          context.read<AuthProvider>().isAuthenticated;
                      final target = isAuth ? '/dashboard' : '/';
                      if (currentRoute != target) {
                        Navigator.of(context)
                            .pushNamedAndRemoveUntil(target, (r) => false);
                      }
                    },
                  ),
                ),
              ),
              const SizedBox(width: 8),
              const Flexible(
                flex: 0,
                child: ByDaniyalBadge(label: 'By Daniyal', compact: true),
              ),
              ...?extraActions,
              const SizedBox(width: 8),
              Builder(
                builder: (scaffoldContext) => _BarIconButton(
                  icon: LucideIcons.menu,
                  onTap: () => Scaffold.of(scaffoldContext).openEndDrawer(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ResumindDrawer extends StatelessWidget {
  final String currentRoute;

  const ResumindDrawer({super.key, required this.currentRoute});

  void _navigate(BuildContext context, String route) {
    Navigator.of(context).pop();
    if (currentRoute == route) return;
    if (route == '/' || route == '/dashboard') {
      Navigator.of(context).pushNamedAndRemoveUntil(route, (r) => false);
    } else {
      Navigator.of(context).pushNamed(route);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.user;
    final quota = auth.weeklyQuota;

    return Drawer(
      backgroundColor: AppColors.space950,
      width: 308,
      shape: Border(
        left: BorderSide(color: Colors.white.withValues(alpha: 0.10)),
      ),
      child: SafeArea(
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 14, 14),
              child: Row(
                children: [
                  const ResumindBrandLogo(iconSize: 36, fontSize: 17),
                  const Spacer(),
                  _BarIconButton(
                    icon: LucideIcons.x,
                    size: 34,
                    onTap: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            Container(height: 1, color: Colors.white.withValues(alpha: 0.08)),

            if (auth.isAuthenticated && user != null)
              Container(
                margin: const EdgeInsets.fromLTRB(14, 14, 14, 4),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.space900,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                AppColors.electric500,
                                AppColors.electric700,
                              ],
                            ),
                            borderRadius: BorderRadius.circular(14),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.electric600
                                    .withValues(alpha: 0.4),
                                blurRadius: 12,
                              ),
                            ],
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            user.initials,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                            ),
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
                                      user.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 14.5,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.electric600
                                          .withValues(alpha: 0.18),
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(
                                        color: AppColors.electric400
                                            .withValues(alpha: 0.4),
                                      ),
                                    ),
                                    child: Text(
                                      user.planLabel.toUpperCase(),
                                      style: const TextStyle(
                                        color: AppColors.electric400,
                                        fontSize: 9,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                user.email,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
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
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _DrawerMiniQuota(
                            label: 'Builds',
                            remaining: quota.resumesRemaining,
                            limit: quota.resumesLimit,
                            depleted: quota.isResumeLimitReached,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _DrawerMiniQuota(
                            label: 'AI Scans',
                            remaining: quota.analysesRemaining,
                            limit: quota.analysesLimit,
                            depleted: quota.isAnalysisLimitReached,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: _DrawerMiniQuota(
                            label: 'Letters',
                            remaining: quota.coverLettersRemaining,
                            limit: quota.coverLettersLimit,
                            depleted: quota.isCoverLetterLimitReached,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _DrawerMiniQuota(
                            label: 'Jobs',
                            remaining: quota.jobSearchesRemaining,
                            limit: quota.jobSearchesLimit,
                            depleted: quota.isJobSearchLimitReached,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

            // Menu Items
            Expanded(
              child: ListView(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                children: [
                  _DrawerNavItem(
                    icon: LucideIcons.home,
                    label: 'Home Showcase',
                    selected: currentRoute == '/',
                    onTap: () => _navigate(context, '/'),
                  ),
                  if (auth.isAuthenticated) ...[
                    const _DrawerSectionLabel('CORE SUITE'),
                    _DrawerNavItem(
                      icon: LucideIcons.layoutDashboard,
                      label: 'Candidate Hub',
                      selected: currentRoute == '/dashboard',
                      onTap: () => _navigate(context, '/dashboard'),
                    ),
                    _DrawerNavItem(
                      icon: LucideIcons.briefcase,
                      label: 'Find Live Jobs & Match',
                      selected: currentRoute == '/jobs',
                      onTap: () => _navigate(context, '/jobs'),
                    ),
                    _DrawerNavItem(
                      icon: LucideIcons.fileEdit,
                      label: 'Resume Builder',
                      selected: currentRoute == '/builder',
                      onTap: () => _navigate(context, '/builder'),
                    ),
                    _DrawerNavItem(
                      icon: LucideIcons.feather,
                      label: 'AI Cover Letter Studio',
                      selected: currentRoute == '/cover-letter',
                      onTap: () => _navigate(context, '/cover-letter'),
                    ),
                    _DrawerNavItem(
                      icon: LucideIcons.fileSearch,
                      label: 'AI Resume Analyzer',
                      selected: currentRoute == '/analyzer',
                      onTap: () => _navigate(context, '/analyzer'),
                    ),
                    const _DrawerSectionLabel('LIBRARY & ACCOUNT'),
                    _DrawerNavItem(
                      icon: LucideIcons.files,
                      label: 'My Saved Resumes',
                      selected: currentRoute == '/resumes',
                      onTap: () => _navigate(context, '/resumes'),
                    ),
                    _DrawerNavItem(
                      icon: LucideIcons.barChart3,
                      label: 'Analysis History',
                      selected: currentRoute == '/analyses',
                      onTap: () => _navigate(context, '/analyses'),
                    ),
                    _DrawerNavItem(
                      icon: LucideIcons.creditCard,
                      label: 'Plans & Pricing',
                      selected: currentRoute == '/pricing',
                      onTap: () => _navigate(context, '/pricing'),
                    ),
                    _DrawerNavItem(
                      icon: LucideIcons.userCheck,
                      label: 'Account, Preferences & Data',
                      selected: currentRoute == '/account',
                      onTap: () => _navigate(context, '/account'),
                    ),
                    if (auth.isAdmin) ...[
                      const _DrawerSectionLabel('ADMINISTRATION'),
                      _DrawerNavItem(
                        icon: LucideIcons.userCog,
                        label: 'Admin Console',
                        selected: currentRoute == '/admin',
                        onTap: () => _navigate(context, '/admin'),
                      ),
                    ],
                  ] else ...[
                    const _DrawerSectionLabel('GET STARTED'),
                    _DrawerNavItem(
                      icon: LucideIcons.logIn,
                      label: 'Sign In',
                      selected: currentRoute == '/login',
                      onTap: () => _navigate(context, '/login'),
                    ),
                    _DrawerNavItem(
                      icon: LucideIcons.userPlus,
                      label: 'Create Free Account',
                      selected: currentRoute == '/register',
                      onTap: () => _navigate(context, '/register'),
                    ),
                    _DrawerNavItem(
                      icon: LucideIcons.creditCard,
                      label: 'Plans & Pricing',
                      selected: currentRoute == '/pricing',
                      onTap: () => _navigate(context, '/pricing'),
                    ),
                  ],
                  const _DrawerSectionLabel('LEGAL'),
                  _DrawerNavItem(
                    icon: LucideIcons.shield,
                    label: 'Privacy Policy',
                    selected: currentRoute == '/privacy',
                    onTap: () => _navigate(context, '/privacy'),
                  ),
                  _DrawerNavItem(
                    icon: LucideIcons.scale,
                    label: 'Terms of Service',
                    selected: currentRoute == '/terms',
                    onTap: () => _navigate(context, '/terms'),
                  ),
                ],
              ),
            ),

            // Footer
            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(color: Colors.white.withValues(alpha: 0.08)),
                ),
              ),
              child: Column(
                children: [
                  if (auth.isAuthenticated) ...[
                    SizedBox(
                      width: double.infinity,
                      height: 44,
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          final nav = Navigator.of(context);
                          nav.pop();
                          await auth.logout();
                          nav.pushNamedAndRemoveUntil('/', (r) => false);
                        },
                        icon: const Icon(LucideIcons.logOut, size: 16),
                        label: const Text('Sign Out'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.rose400,
                          backgroundColor: Colors.transparent,
                          side: BorderSide(
                            color: AppColors.rose500.withValues(alpha: 0.45),
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                  const ByDaniyalBadge(
                    label: 'Developed by Daniyal',
                    compact: false,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DrawerSectionLabel extends StatelessWidget {
  final String text;
  const _DrawerSectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 6),
      child: Text(
        text,
        style: const TextStyle(
          color: AppColors.slate500,
          fontSize: 10.5,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.4,
        ),
      ),
    );
  }
}

class _DrawerMiniQuota extends StatelessWidget {
  final String label;
  final int remaining;
  final int limit;
  final bool depleted;

  const _DrawerMiniQuota({
    required this.label,
    required this.remaining,
    required this.limit,
    required this.depleted,
  });

  @override
  Widget build(BuildContext context) {
    final fraction = limit <= 0 ? 0.0 : (remaining / limit).clamp(0.0, 1.0);
    final color = depleted ? AppColors.amber400 : AppColors.electric400;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style:
                    const TextStyle(color: AppColors.slate400, fontSize: 10.5),
              ),
            ),
            Text(
              '$remaining/$limit',
              style: TextStyle(
                color: depleted ? AppColors.amber400 : Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: Stack(
            children: [
              Container(
                height: 4,
                color: Colors.white.withValues(alpha: 0.08),
              ),
              FractionallySizedBox(
                widthFactor: fraction,
                child: Container(height: 4, color: color),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DrawerNavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _DrawerNavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 3),
      decoration: BoxDecoration(
        color: selected ? AppColors.electric600.withValues(alpha: 0.16) : null,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: selected
              ? AppColors.electric500.withValues(alpha: 0.45)
              : Colors.transparent,
        ),
      ),
      child: ListTile(
        dense: true,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        leading: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 3,
              height: selected ? 18 : 0,
              margin: const EdgeInsets.only(right: 8),
              decoration: BoxDecoration(
                color: AppColors.electric400,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            Icon(
              icon,
              size: 18,
              color: selected ? AppColors.electric400 : AppColors.slate400,
            ),
          ],
        ),
        title: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : AppColors.slate300,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            fontSize: 13.5,
          ),
        ),
        trailing: selected
            ? const Icon(
                LucideIcons.chevronRight,
                size: 15,
                color: AppColors.electric400,
              )
            : null,
        onTap: onTap,
      ),
    );
  }
}
