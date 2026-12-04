import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config/app_icons.dart';
import '../config/theme.dart';

/// Monochrome surface card: near-black fill, crisp 1px white hairline border
/// and a soft depth shadow. An optional [glowColor] only tints the border.
///
/// [blurSigma] is kept for API compatibility; the card is intentionally solid
/// so it is always readable and cheap to render on mobile GPUs.
class GlassPanel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final Color? fillColor;
  final Color? borderColor;
  final Color? glowColor;
  final double blurSigma;

  const GlassPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.borderRadius = 20,
    this.fillColor,
    this.borderColor,
    this.glowColor,
    this.blurSigma = 16,
  });

  @override
  Widget build(BuildContext context) {
    final baseFill = fillColor ?? AppColors.glassFill;
    final resolvedBorder = borderColor ??
        (glowColor != null
            ? glowColor!.withValues(alpha: 0.30)
            : Colors.white.withValues(alpha: 0.10));

    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: baseFill,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: resolvedBorder, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.55),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
          if (glowColor != null)
            BoxShadow(
              color: glowColor!.withValues(alpha: 0.08),
              blurRadius: 28,
              spreadRadius: -6,
            ),
        ],
      ),
      child: Material(
        type: MaterialType.transparency,
        child: child,
      ),
    );
  }
}

/// Primary blue action button with a soft glow, subtle press feedback and a
/// uniform default height (48px).
class Btn3D extends StatefulWidget {
  final Widget child;
  final VoidCallback? onPressed;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final double height;
  final bool fullWidth;
  final bool isLoading;
  final List<Color>? gradientColors;
  final Color? ledgeColor;

  const Btn3D({
    super.key,
    required this.child,
    required this.onPressed,
    this.padding = const EdgeInsets.symmetric(horizontal: 20),
    this.borderRadius = 14,
    this.height = 48,
    this.fullWidth = false,
    this.isLoading = false,
    this.gradientColors,
    this.ledgeColor,
  });

  @override
  State<Btn3D> createState() => _Btn3DState();
}

class _Btn3DState extends State<Btn3D> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null && !widget.isLoading;
    final grad = widget.gradientColors ??
        const [
          Color(0xFF3B82F6),
          Color(0xFF2563EB),
        ];

    return GestureDetector(
      onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
      onTapUp: enabled ? (_) => setState(() => _pressed = false) : null,
      onTapCancel: enabled ? () => setState(() => _pressed = false) : null,
      onTap: enabled ? widget.onPressed : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOutCubic,
        height: widget.height,
        width: widget.fullWidth ? double.infinity : null,
        transform: Matrix4.translationValues(0, _pressed ? 1.5 : 0, 0),
        padding: widget.padding,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: enabled
                ? grad
                : const [
                    AppColors.space800,
                    AppColors.space850,
                  ],
          ),
          borderRadius: BorderRadius.circular(widget.borderRadius),
          border: Border.all(
            color: Colors.white.withValues(alpha: enabled ? 0.22 : 0.06),
            width: 1,
          ),
          boxShadow: enabled
              ? [
                  BoxShadow(
                    color: grad.first.withValues(alpha: _pressed ? 0.20 : 0.38),
                    blurRadius: _pressed ? 10 : 20,
                    offset: const Offset(0, 6),
                  ),
                ]
              : [],
        ),
        child: Center(
          widthFactor: widget.fullWidth ? null : 1,
          child: widget.isLoading
              ? const SizedBox(
                  height: 18,
                  width: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.2,
                    color: Colors.white,
                  ),
                )
              : DefaultTextStyle.merge(
                  style: TextStyle(
                    color: enabled ? Colors.white : AppColors.slate500,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    letterSpacing: 0.1,
                  ),
                  child: IconTheme.merge(
                    data: IconThemeData(
                      color: enabled ? Colors.white : AppColors.slate500,
                    ),
                    child: widget.child,
                  ),
                ),
        ),
      ),
    );
  }
}

/// Black outline secondary button paired cleanly with [Btn3D].
class SecondaryGlassBtn extends StatelessWidget {
  final IconData? icon;
  final String label;
  final VoidCallback? onPressed;
  final double height;
  final double borderRadius;
  final bool fullWidth;
  final Color? accentColor;
  final bool isLoading;

  const SecondaryGlassBtn({
    super.key,
    this.icon,
    required this.label,
    required this.onPressed,
    this.height = 48,
    this.borderRadius = 14,
    this.fullWidth = false,
    this.accentColor,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    final accent = accentColor ?? AppColors.electric400;
    final tinted = accentColor != null;
    return SizedBox(
      height: height,
      width: fullWidth ? double.infinity : null,
      child: OutlinedButton(
        onPressed: isLoading ? null : onPressed,
        style: OutlinedButton.styleFrom(
          backgroundColor: AppColors.space950,
          foregroundColor: Colors.white,
          side: BorderSide(
            color: tinted
                ? accent.withValues(alpha: 0.40)
                : Colors.white.withValues(alpha: 0.16),
            width: 1,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(borderRadius),
          ),
        ),
        child: isLoading
            ? SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2, color: accent),
              )
            : Row(
                mainAxisSize: fullWidth ? MainAxisSize.max : MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 16, color: accent),
                    const SizedBox(width: 7),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

/// Uniform compact action button used inside resume & analysis card rows.
class AppCardActionButton extends StatelessWidget {
  final IconData? icon;
  final String label;
  final VoidCallback? onPressed;
  final bool primary;
  final bool isLoading;
  final Color? accentColor;
  final double height;

  const AppCardActionButton({
    super.key,
    this.icon,
    required this.label,
    required this.onPressed,
    this.primary = false,
    this.isLoading = false,
    this.accentColor,
    this.height = 40,
  });

  @override
  Widget build(BuildContext context) {
    final accent = accentColor ?? AppColors.electric400;
    return SizedBox(
      height: height,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: isLoading ? null : onPressed,
          borderRadius: BorderRadius.circular(11),
          child: Ink(
            decoration: BoxDecoration(
              gradient: primary
                  ? const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [AppColors.electric500, AppColors.electric600],
                    )
                  : null,
              color: primary ? null : AppColors.space950,
              borderRadius: BorderRadius.circular(11),
              border: Border.all(
                color: primary
                    ? Colors.white.withValues(alpha: 0.18)
                    : (accentColor != null
                        ? accent.withValues(alpha: 0.34)
                        : Colors.white.withValues(alpha: 0.14)),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (isLoading)
                    SizedBox(
                      width: 13,
                      height: 13,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: primary ? Colors.white : accent,
                      ),
                    )
                  else if (icon != null)
                    Icon(
                      icon,
                      size: 14,
                      color: primary ? Colors.white : accent,
                    ),
                  if (icon != null || isLoading) const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: primary ? Colors.white : AppColors.slate200,
                        fontSize: 12.2,
                        fontWeight: FontWeight.w700,
                      ),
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

/// Uniform square icon-only button for card delete/secondary actions.
class AppSquareIconButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback? onPressed;
  final double size;

  const AppSquareIconButton({
    super.key,
    required this.icon,
    required this.color,
    required this.onPressed,
    this.size = 40,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: IconButton(
        padding: EdgeInsets.zero,
        onPressed: onPressed,
        icon: Icon(icon, size: 17, color: color),
        style: IconButton.styleFrom(
          backgroundColor: color.withValues(alpha: 0.10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(11),
            side: BorderSide(color: color.withValues(alpha: 0.28)),
          ),
        ),
      ),
    );
  }
}

/// Centered empty-state card with a bordered icon well & primary CTA.
class AppEmptyStateCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Color accentColor;

  const AppEmptyStateCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.onAction,
    this.accentColor = AppColors.electric400,
  });

  @override
  Widget build(BuildContext context) {
    return GlassPanel(
      fillColor: AppColors.space900,
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 28),
      borderRadius: 20,
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: AppColors.space950,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: accentColor.withValues(alpha: 0.40)),
              boxShadow: [
                BoxShadow(
                  color: accentColor.withValues(alpha: 0.16),
                  blurRadius: 18,
                ),
              ],
            ),
            child: Icon(icon, size: 26, color: accentColor),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: 16,
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.slate400,
              fontSize: 12.8,
              height: 1.5,
            ),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 20),
            Btn3D(
              fullWidth: true,
              onPressed: onAction,
              child: Text(actionLabel!),
            ),
          ],
        ],
      ),
    );
  }
}

/// Legacy sparkle painter (kept for API compatibility).
class ThreeStarsPainter extends CustomPainter {
  final Color primaryColor;
  final Color secondaryColor;

  const ThreeStarsPainter({
    this.primaryColor = AppColors.electric400,
    this.secondaryColor = Colors.white,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final mainPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [secondaryColor, primaryColor],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawPath(
        ResumindMarkPainter.sparkle(Offset(w * 0.5, h * 0.5), w * 0.42), mainPaint);
  }

  @override
  bool shouldRepaint(covariant ThreeStarsPainter oldDelegate) =>
      oldDelegate.primaryColor != primaryColor ||
      oldDelegate.secondaryColor != secondaryColor;
}

/// New Resumind AI mark: a blue squircle holding a white folded-corner
/// document with blue text lines and a spark at its lower-right corner.
class ResumindMarkPainter extends CustomPainter {
  final bool drawTile;

  const ResumindMarkPainter({this.drawTile = true});

  static Path sparkle(Offset c, double r) {
    final k = r * 0.20;
    return Path()
      ..moveTo(c.dx, c.dy - r)
      ..cubicTo(c.dx + k, c.dy - k, c.dx + k, c.dy - k, c.dx + r, c.dy)
      ..cubicTo(c.dx + k, c.dy + k, c.dx + k, c.dy + k, c.dx, c.dy + r)
      ..cubicTo(c.dx - k, c.dy + k, c.dx - k, c.dy + k, c.dx - r, c.dy)
      ..cubicTo(c.dx - k, c.dy - k, c.dx - k, c.dy - k, c.dx, c.dy - r)
      ..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    Offset p(double x, double y) => Offset(w * x, h * y);

    if (drawTile) {
      final tile = RRect.fromRectAndRadius(
        Rect.fromLTWH(0, 0, w, h),
        Radius.circular(w * 0.28),
      );
      canvas.drawRRect(
        tile,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF60A5FA), Color(0xFF2563EB), Color(0xFF1E40AF)],
            stops: [0.0, 0.55, 1.0],
          ).createShader(Rect.fromLTWH(0, 0, w, h)),
      );
      canvas.drawRRect(
        tile.deflate(w * 0.006),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.014
          ..color = Colors.white.withValues(alpha: 0.28),
      );
    }

    // Document body with folded top-right corner.
    const l = 0.28, t = 0.19, r = 0.68, b = 0.79, f = 0.15;
    final doc = Path()
      ..moveTo(w * l, h * t)
      ..lineTo(w * (r - f), h * t)
      ..lineTo(w * r, h * (t + f))
      ..lineTo(w * r, h * b)
      ..lineTo(w * l, h * b)
      ..close();
    canvas.drawShadow(doc, Colors.black.withValues(alpha: 0.35), w * 0.03, false);
    canvas.drawPath(doc, Paint()..color = Colors.white);
    canvas.drawPath(
      Path()
        ..moveTo(w * (r - f), h * t)
        ..lineTo(w * (r - f), h * (t + f))
        ..lineTo(w * r, h * (t + f))
        ..close(),
      Paint()..color = const Color(0xFFBFDBFE),
    );

    // Text lines.
    final line = Paint()
      ..color = const Color(0xFF2563EB)
      ..strokeWidth = h * 0.045
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(p(0.355, 0.43), p(0.585, 0.43), line);
    canvas.drawLine(p(0.355, 0.54), p(0.585, 0.54), line);
    canvas.drawLine(p(0.355, 0.65), p(0.47, 0.65), line);

    // Spark.
    final sc = p(0.69, 0.72);
    final sp = sparkle(sc, w * 0.22);
    canvas.drawPath(
      sp,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.045
        ..strokeJoin = StrokeJoin.round
        ..color = const Color(0xFF1D4ED8),
    );
    canvas.drawPath(sp, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant ResumindMarkPainter oldDelegate) =>
      oldDelegate.drawTile != drawTile;
}

class ResumindLogoIcon extends StatelessWidget {
  final double size;
  final double borderRadius;

  const ResumindLogoIcon({
    super.key,
    this.size = 36,
    this.borderRadius = 12,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.28),
        boxShadow: [
          BoxShadow(
            color: AppColors.electric600.withValues(alpha: 0.45),
            blurRadius: size * 0.5,
            offset: Offset(0, size * 0.1),
          ),
        ],
      ),
      child: CustomPaint(
        size: Size(size, size),
        painter: const ResumindMarkPainter(),
      ),
    );
  }
}

/// Brand Title: "Resumind" in extra-bold white + space + "AI" as plain inline electric-blue text (#60A5FA).
class ResumindBrandLogo extends StatelessWidget {
  final double iconSize;
  final double fontSize;
  final VoidCallback? onTap;

  const ResumindBrandLogo({
    super.key,
    this.iconSize = 36,
    this.fontSize = 18,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final row = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ResumindLogoIcon(size: iconSize),
        const SizedBox(width: 10),
        Flexible(
          child: RichText(
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            text: TextSpan(
              children: [
                TextSpan(
                  text: 'Resumind ',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: fontSize,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                  ),
                ),
                TextSpan(
                  text: 'AI',
                  style: TextStyle(
                    color: AppColors.electric400,
                    fontSize: fontSize,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );

    if (onTap == null) return row;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: row,
    );
  }
}

class ByDaniyalBadge extends StatelessWidget {
  final String label;
  final bool compact;

  const ByDaniyalBadge({
    super.key,
    this.label = 'By Daniyal',
    this.compact = true,
  });

  Future<void> _openPortfolio() async {
    final uri = Uri.parse('https://m-daniyal.vercel.app');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: _openPortfolio,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 10 : 14,
          vertical: compact ? 5.5 : 7.5,
        ),
        decoration: BoxDecoration(
          color: AppColors.space950,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: AppColors.electric400,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.electric500.withValues(alpha: 0.8),
                    blurRadius: 6,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: AppColors.slate200,
                  fontSize: compact ? 11.5 : 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 4),
            Icon(
              LucideIcons.externalLink,
              size: compact ? 11 : 12,
              color: AppColors.electric400,
            ),
          ],
        ),
      ),
    );
  }
}

/// Signature animated Resumind AI loader: a blue comet orbit around the logo mark.
class ResumindLoader extends StatefulWidget {
  final double size;
  final String? label;

  const ResumindLoader({
    super.key,
    this.size = 54,
    this.label,
  });

  @override
  State<ResumindLoader> createState() => _ResumindLoaderState();
}

class _ResumindLoaderState extends State<ResumindLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: s,
          height: s,
          child: Stack(
            alignment: Alignment.center,
            children: [
              AnimatedBuilder(
                animation: _controller,
                builder: (_, _) => Transform.rotate(
                  angle: _controller.value * 6.2831853,
                  child: CustomPaint(
                    size: Size(s, s),
                    painter: const _OrbitalLoaderPainter(),
                  ),
                ),
              ),
              Container(
                width: s * 0.58,
                height: s * 0.58,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(s * 0.16),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.electric500.withValues(alpha: 0.35),
                      blurRadius: 16,
                    ),
                  ],
                ),
                child: CustomPaint(
                  size: Size(s * 0.58, s * 0.58),
                  painter: const ResumindMarkPainter(),
                ),
              ),
            ],
          ),
        ),
        if (widget.label != null) ...[
          const SizedBox(height: 14),
          Text(
            widget.label!,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.slate300,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ],
    );
  }
}

class _OrbitalLoaderPainter extends CustomPainter {
  const _OrbitalLoaderPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width / 2) - 3;
    final rect = Rect.fromCircle(center: center, radius: radius);

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.08)
        ..strokeWidth = 2
        ..style = PaintingStyle.stroke,
    );

    canvas.drawArc(
      rect,
      0.2,
      2.2,
      false,
      Paint()
        ..shader = const SweepGradient(
          startAngle: 0,
          endAngle: 3.14159,
          colors: [
            Color(0x003B82F6),
            AppColors.electric500,
            AppColors.electric400,
          ],
        ).createShader(rect)
        ..strokeWidth = 3
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _OrbitalLoaderPainter oldDelegate) => false;
}
