import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../models/weather.dart';

/// Animated vector weather icon.
///
/// Icons are drawn with a `CustomPainter` rather than static assets so every
/// condition gets real motion: sun rays rotate, clouds drift, rain and snow
/// fall, lightning flashes. Motion stops when the platform requests reduced
/// animations.
class WeatherIcon extends StatefulWidget {
  const WeatherIcon({
    super.key,
    required this.kind,
    this.isDay = true,
    this.size = 64,
    this.animate = true,
  });

  final WeatherKind kind;
  final bool isDay;
  final double size;
  final bool animate;

  @override
  State<WeatherIcon> createState() => _WeatherIconState();
}

class _WeatherIconState extends State<WeatherIcon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    );
    _maybeStart();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _maybeStart();
  }

  @override
  void didUpdateWidget(covariant WeatherIcon oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.animate != widget.animate) _maybeStart();
  }

  void _maybeStart() {
    final disable = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (widget.animate && !disable) {
      if (!_controller.isAnimating) _controller.repeat();
    } else {
      _controller.stop();
      _controller.value = 0.35;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return RepaintBoundary(
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            return CustomPaint(
              painter: _WeatherPainter(
                kind: widget.kind,
                isDay: widget.isDay,
                t: _controller.value,
                scheme: scheme,
              ),
            );
          },
        ),
      ),
    );
  }
}

class _WeatherPainter extends CustomPainter {
  const _WeatherPainter({
    required this.kind,
    required this.isDay,
    required this.t,
    required this.scheme,
  });

  final WeatherKind kind;
  final bool isDay;
  final double t;
  final ColorScheme scheme;

  static const Color _sun = Color(0xFFFBBF24);
  static const Color _moon = Color(0xFFCBD5E1);
  static const Color _cloudLight = Color(0xFFCBD5E1);
  static const Color _cloudDark = Color(0xFF94A3B8);
  static const Color _rain = Color(0xFF60A5FA);
  static const Color _snow = Color(0xFFE2E8F0);
  static const Color _bolt = Color(0xFFFACC15);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final phase = t * 2 * math.pi;

    switch (kind) {
      case WeatherKind.clear:
        isDay
            ? _drawSun(canvas, s, phase, scale: 1.0)
            : _drawMoon(canvas, s, phase);
      case WeatherKind.partlyCloudy:
        isDay
            ? _drawSun(
                canvas,
                s,
                phase,
                scale: 0.72,
                offset: Offset(-s * 0.12, -s * 0.12),
              )
            : _drawMoon(
                canvas,
                s,
                phase,
                scale: 0.72,
                offset: Offset(-s * 0.12, -s * 0.12),
              );
        _drawCloud(
          canvas,
          s,
          phase,
          offset: Offset(s * 0.08, s * 0.12),
          dark: false,
        );
      case WeatherKind.overcast:
        _drawCloud(
          canvas,
          s,
          phase,
          offset: Offset(-s * 0.06, -s * 0.04),
          dark: true,
          scale: 0.9,
        );
        _drawCloud(
          canvas,
          s,
          phase,
          offset: Offset(s * 0.06, s * 0.10),
          dark: false,
        );
      case WeatherKind.fog:
        _drawCloud(
          canvas,
          s,
          phase,
          offset: Offset(0, -s * 0.12),
          dark: false,
          scale: 0.85,
        );
        _drawFog(canvas, s, phase);
      case WeatherKind.drizzle:
        _drawCloud(canvas, s, phase, offset: Offset(0, -s * 0.10), dark: false);
        _drawRain(canvas, s, phase, drops: 3, length: 0.10);
      case WeatherKind.rain:
        _drawCloud(canvas, s, phase, offset: Offset(0, -s * 0.10), dark: false);
        _drawRain(canvas, s, phase, drops: 4, length: 0.16);
      case WeatherKind.heavyRain:
        _drawCloud(canvas, s, phase, offset: Offset(0, -s * 0.10), dark: true);
        _drawRain(canvas, s, phase, drops: 5, length: 0.20, heavy: true);
      case WeatherKind.snow:
        _drawCloud(canvas, s, phase, offset: Offset(0, -s * 0.10), dark: false);
        _drawSnow(canvas, s, phase, flakes: 4);
      case WeatherKind.heavySnow:
        _drawCloud(canvas, s, phase, offset: Offset(0, -s * 0.10), dark: true);
        _drawSnow(canvas, s, phase, flakes: 6);
      case WeatherKind.thunderstorm:
        _drawCloud(canvas, s, phase, offset: Offset(0, -s * 0.12), dark: true);
        _drawBolt(canvas, s, phase);
      case WeatherKind.unknown:
        _drawCloud(canvas, s, phase, offset: Offset(0, 0), dark: false);
    }
  }

  void _drawSun(
    Canvas canvas,
    double s,
    double phase, {
    double scale = 1.0,
    Offset offset = Offset.zero,
  }) {
    final center = Offset(s / 2, s / 2) + offset;
    final r = s * 0.22 * scale;

    // Rotating rays.
    final rayPaint = Paint()
      ..color = _sun.withValues(alpha: 0.9)
      ..strokeWidth = s * 0.045 * scale
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    const rays = 8;
    for (var i = 0; i < rays; i++) {
      final a = phase * 0.5 + i * (2 * math.pi / rays);
      final inner = r * 1.35;
      final outer = r * (1.75 + 0.12 * math.sin(phase * 2 + i));
      canvas.drawLine(
        center + Offset(math.cos(a) * inner, math.sin(a) * inner),
        center + Offset(math.cos(a) * outer, math.sin(a) * outer),
        rayPaint,
      );
    }

    // Disc with a soft glow.
    canvas.drawCircle(
      center,
      r * 1.25,
      Paint()..color = _sun.withValues(alpha: 0.18),
    );
    canvas.drawCircle(center, r, Paint()..color = _sun);
  }

  void _drawMoon(
    Canvas canvas,
    double s,
    double phase, {
    double scale = 1.0,
    Offset offset = Offset.zero,
  }) {
    final center = Offset(s / 2, s / 2) + offset;
    final r = s * 0.24 * scale;

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(0.25 * math.sin(phase * 0.5));
    canvas.drawCircle(Offset.zero, r, Paint()..color = _moon);
    // Cut out a crescent.
    canvas.drawCircle(
      Offset(r * 0.42, -r * 0.18),
      r * 0.86,
      Paint()..color = scheme.surface.withValues(alpha: 0.0),
    );
    canvas.restore();

    // Twinkling stars.
    final starPaint = Paint()..color = _moon.withValues(alpha: 0.9);
    for (var i = 0; i < 3; i++) {
      final a = i * 2.1 + phase * 0.15;
      final pos = center + Offset(math.cos(a) * r * 1.7, math.sin(a) * r * 1.5);
      final twinkle = 0.4 + 0.6 * (0.5 + 0.5 * math.sin(phase * 2 + i * 1.7));
      canvas.drawCircle(
        pos,
        s * 0.018 * (0.6 + twinkle * 0.6),
        starPaint..color = _moon.withValues(alpha: twinkle),
      );
    }
  }

  void _drawCloud(
    Canvas canvas,
    double s,
    double phase, {
    required Offset offset,
    required bool dark,
    double scale = 1.0,
  }) {
    final drift = Offset(math.sin(phase) * s * 0.025, 0);
    final base = Offset(s / 2, s / 2) + offset + drift;
    final color = dark ? _cloudDark : _cloudLight;
    final paint = Paint()..color = color;

    final w = s * 0.42 * scale;
    final h = s * 0.22 * scale;

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: base + Offset(0, h * 0.35),
          width: w * 2,
          height: h * 1.1,
        ),
        Radius.circular(h * 0.55),
      ),
      paint,
    );
    canvas.drawCircle(base + Offset(-w * 0.45, 0), h * 0.72, paint);
    canvas.drawCircle(base + Offset(w * 0.12, -h * 0.35), h * 0.92, paint);
    canvas.drawCircle(base + Offset(w * 0.6, h * 0.05), h * 0.6, paint);
  }

  void _drawFog(Canvas canvas, double s, double phase) {
    final paint = Paint()
      ..color = _cloudDark.withValues(alpha: 0.75)
      ..strokeWidth = s * 0.05
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    for (var i = 0; i < 3; i++) {
      final y = s * (0.58 + i * 0.11);
      final shift = math.sin(phase + i * 1.3) * s * 0.06;
      final half = s * (0.26 - i * 0.03);
      canvas.drawLine(
        Offset(s / 2 - half + shift, y),
        Offset(s / 2 + half + shift, y),
        paint,
      );
    }
  }

  void _drawRain(
    Canvas canvas,
    double s,
    double phase, {
    required int drops,
    required double length,
    bool heavy = false,
  }) {
    final paint = Paint()
      ..color = _rain.withValues(alpha: heavy ? 0.95 : 0.8)
      ..strokeWidth = s * (heavy ? 0.045 : 0.038)
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    for (var i = 0; i < drops; i++) {
      final x = s * (0.30 + (i / (drops - 1)) * 0.40);
      // Each drop falls with its own offset so the pattern never looks rigid.
      final progress = ((t * (heavy ? 3.2 : 2.4)) + i * 0.37) % 1.0;
      final y = s * (0.52 + progress * 0.34);
      final alpha = progress < 0.15
          ? progress / 0.15
          : progress > 0.8
          ? (1 - progress) / 0.2
          : 1.0;
      canvas.drawLine(
        Offset(x - s * 0.02, y),
        Offset(x - s * 0.02 - s * 0.03, y + s * length),
        paint..color = _rain.withValues(alpha: 0.85 * alpha),
      );
    }
  }

  void _drawSnow(Canvas canvas, double s, double phase, {required int flakes}) {
    for (var i = 0; i < flakes; i++) {
      final x = s * (0.28 + (i / (flakes - 1)) * 0.44);
      final progress = ((t * 1.6) + i * 0.29) % 1.0;
      final sway = math.sin(phase * 1.5 + i) * s * 0.03;
      final y = s * (0.52 + progress * 0.34);
      final alpha = progress < 0.15
          ? progress / 0.15
          : progress > 0.8
          ? (1 - progress) / 0.2
          : 1.0;
      canvas.drawCircle(
        Offset(x + sway, y),
        s * 0.028,
        Paint()..color = _snow.withValues(alpha: alpha),
      );
    }
  }

  void _drawBolt(Canvas canvas, double s, double phase) {
    // Flash briefly twice per cycle.
    final flash = math.sin(phase * 3).abs() > 0.92 ? 1.0 : 0.55;
    final path = Path()
      ..moveTo(s * 0.52, s * 0.46)
      ..lineTo(s * 0.42, s * 0.66)
      ..lineTo(s * 0.50, s * 0.66)
      ..lineTo(s * 0.44, s * 0.86)
      ..lineTo(s * 0.60, s * 0.60)
      ..lineTo(s * 0.52, s * 0.60)
      ..close();
    canvas.drawPath(path, Paint()..color = _bolt.withValues(alpha: flash));
  }

  @override
  bool shouldRepaint(_WeatherPainter oldDelegate) =>
      oldDelegate.t != t ||
      oldDelegate.kind != kind ||
      oldDelegate.isDay != isDay ||
      oldDelegate.scheme != scheme;
}
