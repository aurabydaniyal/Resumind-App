import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../config/app_icons.dart';

import '../config/theme.dart';
import '../models/user_model.dart';
import 'glass_panel.dart';

class CountdownBreakdown {
  final int days;
  final int hours;
  final int minutes;
  final int seconds;
  final bool isExpired;

  const CountdownBreakdown({
    required this.days,
    required this.hours,
    required this.minutes,
    required this.seconds,
    required this.isExpired,
  });

  String get formattedInline =>
      '${days.toString().padLeft(2, '0')}d '
      '${hours.toString().padLeft(2, '0')}h '
      '${minutes.toString().padLeft(2, '0')}m '
      '${seconds.toString().padLeft(2, '0')}s';

  static CountdownBreakdown fromTarget(DateTime? target) {
    if (target == null) {
      return const CountdownBreakdown(
        days: 6,
        hours: 23,
        minutes: 59,
        seconds: 59,
        isExpired: false,
      );
    }
    final diff = target.toLocal().difference(DateTime.now());
    if (diff.isNegative || diff.inSeconds <= 0) {
      return const CountdownBreakdown(
        days: 0,
        hours: 0,
        minutes: 0,
        seconds: 0,
        isExpired: true,
      );
    }
    final totalSecs = diff.inSeconds;
    final d = totalSecs ~/ 86400;
    final h = (totalSecs % 86400) ~/ 3600;
    final m = (totalSecs % 3600) ~/ 60;
    final s = totalSecs % 60;
    return CountdownBreakdown(
      days: d,
      hours: h,
      minutes: m,
      seconds: s,
      isExpired: false,
    );
  }
}

/// Live 1-second ticking inline countdown pill.
class LiveCountdownPill extends StatefulWidget {
  final String? resetAtIso;
  final String prefix;
  final VoidCallback? onExpired;

  const LiveCountdownPill({
    super.key,
    required this.resetAtIso,
    this.prefix = 'Resets in:',
    this.onExpired,
  });

  @override
  State<LiveCountdownPill> createState() => _LiveCountdownPillState();
}

class _LiveCountdownPillState extends State<LiveCountdownPill> {
  Timer? _timer;
  late DateTime? _target;
  late CountdownBreakdown _remaining;
  bool _expiredNotified = false;

  @override
  void initState() {
    super.initState();
    _initTarget();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  @override
  void didUpdateWidget(covariant LiveCountdownPill oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.resetAtIso != widget.resetAtIso) {
      _expiredNotified = false;
      _initTarget();
    }
  }

  void _initTarget() {
    _target =
        widget.resetAtIso != null ? DateTime.tryParse(widget.resetAtIso!) : null;
    _remaining = CountdownBreakdown.fromTarget(_target);
  }

  void _tick() {
    if (!mounted) return;
    final next = CountdownBreakdown.fromTarget(_target);
    setState(() => _remaining = next);
    if (next.isExpired && !_expiredNotified) {
      _expiredNotified = true;
      widget.onExpired?.call();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.amber500.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.amber400.withValues(alpha: 0.45)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(LucideIcons.clock, size: 13, color: AppColors.amber400),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              '${widget.prefix} ${_remaining.formattedInline}',
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.amber400,
                fontSize: 12,
                fontWeight: FontWeight.w700,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> showWeeklyLimitModal({
  required BuildContext context,
  required String limitType, // 'resume' | 'analysis' | 'coverLetter' | 'jobSearch'
  required WeeklyQuota quota,
  VoidCallback? onViewQuotaInfo,
}) async {
  await showDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierColor: Colors.black.withValues(alpha: 0.78),
    builder: (ctx) => _WeeklyLimitDialog(
      limitType: limitType,
      quota: quota,
      onViewQuotaInfo: () {
        Navigator.of(ctx).pop();
        if (onViewQuotaInfo != null) {
          onViewQuotaInfo();
        } else {
          Navigator.of(context).pushNamed('/account');
        }
      },
    ),
  );
}

class _WeeklyLimitDialog extends StatefulWidget {
  final String limitType;
  final WeeklyQuota quota;
  final VoidCallback onViewQuotaInfo;

  const _WeeklyLimitDialog({
    required this.limitType,
    required this.quota,
    required this.onViewQuotaInfo,
  });

  @override
  State<_WeeklyLimitDialog> createState() => _WeeklyLimitDialogState();
}

class _WeeklyLimitDialogState extends State<_WeeklyLimitDialog> {
  Timer? _timer;
  late final DateTime? _target;
  late CountdownBreakdown _remaining;

  @override
  void initState() {
    super.initState();
    _target = widget.quota.resetDateTime;
    _remaining = CountdownBreakdown.fromTarget(_target);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        _remaining = CountdownBreakdown.fromTarget(_target);
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  ({String title, String message, int used, int limit}) _copyForType() {
    final q = widget.quota;
    switch (widget.limitType) {
      case 'resume':
        return (
          title: 'Weekly Resume Creation Limit Reached',
          message:
              'You have used all ${q.resumesUsed} / ${q.resumesLimit} new resume builds for this week. You can still freely edit and export PDFs for any of your existing saved resumes, or return once your weekly quota resets.',
          used: q.resumesUsed,
          limit: q.resumesLimit,
        );
      case 'coverLetter':
        return (
          title: 'Weekly Cover Letter Limit Reached',
          message:
              'You have used all ${q.coverLettersUsed} / ${q.coverLettersLimit} AI cover letter generations for this week. You can continue editing and exporting your saved letters anytime until your weekly reset.',
          used: q.coverLettersUsed,
          limit: q.coverLettersLimit,
        );
      case 'jobSearch':
        return (
          title: 'Weekly Job Search Limit Reached',
          message:
              'You have used all ${q.jobSearchesUsed} / ${q.jobSearchesLimit} live job discovery searches for this week. Your saved jobs, match breakdowns, and tailoring tools remain fully available until your quota resets.',
          used: q.jobSearchesUsed,
          limit: q.jobSearchesLimit,
        );
      case 'analysis':
      default:
        return (
          title: 'Weekly ATS Analysis Limit Reached',
          message:
              'You have used all ${q.analysesUsed} / ${q.analysesLimit} AI ATS resume analyses for this week. You can review all your saved intelligence reports anytime, and your analysis quota will automatically replenish when the timer finishes.',
          used: q.analysesUsed,
          limit: q.analysesLimit,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final copy = _copyForType();
    final resetLabel = _target != null
        ? 'Resets on ${DateFormat('EEE, MMM d, yyyy • hh:mm a').format(_target!.toLocal())}'
        : 'Automatically resets every 7 days';

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: GlassPanel(
          padding: const EdgeInsets.all(22),
          borderRadius: 24,
          borderColor: AppColors.amber500.withValues(alpha: 0.4),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.amber500.withValues(alpha: 0.16),
                    border: Border.all(
                      color: AppColors.amber400.withValues(alpha: 0.55),
                      width: 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.amber500.withValues(alpha: 0.25),
                        blurRadius: 18,
                      ),
                    ],
                  ),
                  child: const Icon(
                    LucideIcons.clock,
                    color: AppColors.amber400,
                    size: 28,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppColors.amber500.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: AppColors.amber400.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Text(
                    'Weekly Fair-Use Protection (${copy.limit} / Week)',
                    style: const TextStyle(
                      color: AppColors.amber400,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  copy.title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18.5,
                    fontWeight: FontWeight.w800,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  copy.message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.slate300,
                    fontSize: 13,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    _CountdownBox(
                      value: _remaining.days.toString().padLeft(2, '0'),
                      label: 'Days',
                    ),
                    const SizedBox(width: 8),
                    _CountdownBox(
                      value: _remaining.hours.toString().padLeft(2, '0'),
                      label: 'Hours',
                    ),
                    const SizedBox(width: 8),
                    _CountdownBox(
                      value: _remaining.minutes.toString().padLeft(2, '0'),
                      label: 'Mins',
                    ),
                    const SizedBox(width: 8),
                    _CountdownBox(
                      value: _remaining.seconds.toString().padLeft(2, '0'),
                      label: 'Secs',
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  resetLabel,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.slate400,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: SecondaryGlassBtn(
                        label: 'View Quota Info',
                        height: 46,
                        fullWidth: true,
                        onPressed: widget.onViewQuotaInfo,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Btn3D(
                        height: 46,
                        fullWidth: true,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text(
                          'Got It, Thanks',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CountdownBox extends StatelessWidget {
  final String value;
  final String label;

  const _CountdownBox({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.space850,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: AppColors.amber500.withValues(alpha: 0.35),
          ),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(
                color: AppColors.amber400,
                fontSize: 20,
                fontWeight: FontWeight.w800,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label.toUpperCase(),
              style: const TextStyle(
                color: AppColors.slate400,
                fontSize: 9.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.6,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
