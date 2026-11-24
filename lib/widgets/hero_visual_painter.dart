import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// Full-screen animated backdrop: pure black canvas, a faint blue horizon glow,
/// a slowly rotating wireframe globe with an orbiting satellite, a scrolling
/// perspective grid floor and sparse twinkling dust.
class HeroVisualBackground extends StatefulWidget {
  final Widget child;
  final double intensity;

  const HeroVisualBackground({
    super.key,
    required this.child,
    this.intensity = 1.0,
  });

  @override
  State<HeroVisualBackground> createState() => _HeroVisualBackgroundState();
}

class _HeroVisualBackgroundState extends State<HeroVisualBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 26),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: RepaintBoundary(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                return CustomPaint(
                  painter: HeroVisualPainter(
                    progress: _controller.value,
                    intensity: widget.intensity,
                  ),
                );
              },
            ),
          ),
        ),
        widget.child,
      ],
    );
  }
}

class _Dust {
  final double x;
  final double y;
  final double radius;
  final double phase;
  final int speed;
  const _Dust(this.x, this.y, this.radius, this.phase, this.speed);
}

class HeroVisualPainter extends CustomPainter {
  final double progress;
  final double intensity;

  static const Color _blue = Color(0xFF3B82F6);
  static const Color _blueLight = Color(0xFF60A5FA);

  static final List<_Dust> _dust = () {
    final rng = math.Random(11);
    return List.generate(54, (_) {
      return _Dust(
        rng.nextDouble(),
        rng.nextDouble(),
        0.6 + rng.nextDouble() * 1.3,
        rng.nextDouble() * math.pi * 2,
        1 + rng.nextInt(3),
      );
    });
  }();

  HeroVisualPainter({
    required this.progress,
    this.intensity = 1.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final k = intensity.clamp(0.0, 1.5);
    final t = progress * math.pi * 2;

    // Black base.
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, h),
      Paint()..color = Colors.black,
    );

    final globeR = math.min(w, 430) * 0.30;
    final center = Offset(w / 2, math.min(h * 0.27, 215));

    // Soft blue halo behind the globe.
    canvas.drawCircle(
      center,
      globeR * 2.1,
      Paint()
        ..shader = RadialGradient(
          colors: [
            _blue.withValues(alpha: 0.20 * k),
            _blue.withValues(alpha: 0.05 * k),
            Colors.transparent,
          ],
          stops: const [0.0, 0.5, 1.0],
        ).createShader(Rect.fromCircle(center: center, radius: globeR * 2.1)),
    );

    _paintGrid(canvas, size, k);
    _paintDust(canvas, size, k, t);
    _paintGlobe(canvas, center, globeR, k, t);
  }

  void _paintGrid(Canvas canvas, Size size, double k) {
    final w = size.width;
    final h = size.height;
    final horizon = h * 0.64;
    final floorH = h - horizon;
    if (floorH <= 0) return;

    final vp = Offset(w / 2, horizon);

    // Receding verticals.
    const columns = 14;
    for (var i = 0; i <= columns; i++) {
      final bx = w / 2 + (i - columns / 2) * (w * 0.28);
      final shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.transparent,
          _blue.withValues(alpha: 0.26 * k),
        ],
      ).createShader(Rect.fromLTWH(0, horizon, w, floorH));
      canvas.drawLine(
        vp,
        Offset(bx, h),
        Paint()
          ..shader = shader
          ..strokeWidth = 1,
      );
    }

    // Horizontals scrolling toward the viewer (integer cycles => seamless loop).
    const rows = 9;
    final scroll = (progress * 13) % 1.0;
    for (var i = 0; i < rows; i++) {
      final z = ((i + scroll) / rows);
      final y = horizon + floorH * math.pow(z, 2.3).toDouble();
      final alpha = (0.05 + 0.28 * z) * k;
      canvas.drawLine(
        Offset(0, y),
        Offset(w, y),
        Paint()
          ..color = _blue.withValues(alpha: alpha.clamp(0.0, 1.0))
          ..strokeWidth = 1,
      );
    }

    // Horizon glow line.
    canvas.drawLine(
      Offset(w * 0.1, horizon),
      Offset(w * 0.9, horizon),
      Paint()
        ..shader = LinearGradient(
          colors: [
            Colors.transparent,
            _blueLight.withValues(alpha: 0.45 * k),
            Colors.transparent,
          ],
        ).createShader(Rect.fromLTWH(0, horizon, w, 1))
        ..strokeWidth = 1.2,
    );
  }

  void _paintDust(Canvas canvas, Size size, double k, double t) {
    final paint = Paint();
    for (final d in _dust) {
      final twinkle = 0.5 + 0.5 * math.sin(t * d.speed + d.phase);
      paint.color = Colors.white.withValues(alpha: (0.06 + 0.34 * twinkle) * k);
      canvas.drawCircle(
        Offset(d.x * size.width, d.y * size.height),
        d.radius,
        paint,
      );
    }
  }

  void _paintGlobe(Canvas canvas, Offset c, double r, double k, double t) {
    const tilt = 0.42;
    final cosT = math.cos(tilt);
    final sinT = math.sin(tilt);
    final rot = t;
    final cosR = math.cos(rot);
    final sinR = math.sin(rot);

    // Returns (screenX, screenY, depth) for a lat/lon point on the unit sphere.
    (double, double, double) project(double lat, double lon) {
      final x = math.cos(lat) * math.sin(lon);
      final y = -math.sin(lat);
      final z = math.cos(lat) * math.cos(lon);
      // Rotate around Y.
      final x1 = x * cosR + z * sinR;
      final z1 = -x * sinR + z * cosR;
      // Tilt around X.
      final y2 = y * cosT - z1 * sinT;
      final z2 = y * sinT + z1 * cosT;
      return (c.dx + x1 * r, c.dy + y2 * r, z2);
    }

    final front = Path();
    final back = Path();

    void addSegment((double, double, double) a, (double, double, double) b) {
      final target = (a.$3 + b.$3) / 2 >= 0 ? front : back;
      target
        ..moveTo(a.$1, a.$2)
        ..lineTo(b.$1, b.$2);
    }

    // Latitude rings.
    const segs = 40;
    for (var li = -5; li <= 5; li++) {
      final lat = li * math.pi / 12;
      var prev = project(lat, 0);
      for (var s = 1; s <= segs; s++) {
        final cur = project(lat, s * 2 * math.pi / segs);
        addSegment(prev, cur);
        prev = cur;
      }
    }

    // Meridians.
    const meridians = 12;
    const msegs = 28;
    for (var m = 0; m < meridians; m++) {
      final lon = m * 2 * math.pi / meridians;
      var prev = project(-math.pi / 2, lon);
      for (var s = 1; s <= msegs; s++) {
        final lat = -math.pi / 2 + s * math.pi / msegs;
        final cur = project(lat, lon);
        addSegment(prev, cur);
        prev = cur;
      }
    }

    canvas.drawPath(
      back,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8
        ..color = _blue.withValues(alpha: 0.10 * k),
    );
    canvas.drawPath(
      front,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0
        ..color = _blueLight.withValues(alpha: 0.34 * k),
    );

    // Bright nodes on the front hemisphere.
    final nodes = <Offset>[];
    for (var li = -2; li <= 2; li++) {
      for (var lo = 0; lo < 12; lo += 2) {
        final p = project(li * math.pi / 6, lo * math.pi / 6);
        if (p.$3 > 0.15) nodes.add(Offset(p.$1, p.$2));
      }
    }
    canvas.drawPoints(
      ui.PointMode.points,
      nodes,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.75 * k)
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round,
    );

    // Rim light.
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = _blueLight.withValues(alpha: 0.42 * k),
    );

    // Orbit ring with satellite.
    final orbitRx = r * 1.55;
    final orbitRy = r * 0.42;
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(-0.38);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset.zero,
        width: orbitRx * 2,
        height: orbitRy * 2,
      ),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = Colors.white.withValues(alpha: 0.16 * k),
    );
    final sat = Offset(orbitRx * math.cos(t * 2), orbitRy * math.sin(t * 2));
    canvas.drawCircle(
      sat,
      9,
      Paint()
        ..color = _blue.withValues(alpha: 0.35 * k)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
    canvas.drawCircle(sat, 3.2, Paint()..color = Colors.white);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant HeroVisualPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.intensity != intensity;
}
