import 'package:flutter/material.dart';

import '../config/app_icons.dart';
import '../config/theme.dart';

/// Primary 5-module bottom navigation bar styled in the Pure Black + White +
/// Electric Blue glass theme. Safe on narrow 360dp viewports.
class ResumindBottomNav extends StatelessWidget {
  final String currentRoute;

  const ResumindBottomNav({super.key, required this.currentRoute});

  static const _items = [
    (
      route: '/dashboard',
      label: 'Dashboard',
      icon: LucideIcons.layoutDashboard,
    ),
    (
      route: '/jobs',
      label: 'Find Jobs',
      icon: LucideIcons.briefcase,
    ),
    (
      route: '/builder',
      label: 'Builder',
      icon: LucideIcons.fileEdit,
    ),
    (
      route: '/cover-letter',
      label: 'Cover Letter',
      icon: LucideIcons.feather,
    ),
    (
      route: '/analyzer',
      label: 'Analyzer',
      icon: LucideIcons.fileSearch,
    ),
  ];

  void _onTap(BuildContext context, String route) {
    if (currentRoute == route) return;
    if (route == '/dashboard') {
      Navigator.of(context).pushNamedAndRemoveUntil('/dashboard', (r) => false);
    } else {
      Navigator.of(context).pushReplacementNamed(route);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.space950,
        border: Border(
          top: BorderSide(color: Colors.white.withValues(alpha: 0.10)),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.electric600.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(
            children: _items.map((item) {
              final active = currentRoute == item.route;
              return Expanded(
                child: InkWell(
                  onTap: () => _onTap(context, item.route),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 2,
                      vertical: 6,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: active
                                ? AppColors.electric600.withValues(alpha: 0.20)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: active
                                  ? AppColors.electric400.withValues(alpha: 0.45)
                                  : Colors.transparent,
                            ),
                          ),
                          child: Icon(
                            item.icon,
                            size: 18.5,
                            color: active
                                ? AppColors.electric400
                                : AppColors.slate400,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          item.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: active ? Colors.white : AppColors.slate400,
                            fontSize: 10,
                            fontWeight:
                                active ? FontWeight.w700 : FontWeight.w500,
                            letterSpacing: -0.1,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ),
    );
  }
}
