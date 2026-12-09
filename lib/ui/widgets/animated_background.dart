import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Soft animated gradient background with slowly drifting light blobs.
///
/// The animation is cheap: two blurred circles driven by a single ticker, and
/// it respects the platform's reduce-motion setting by settling on a static
/// frame when animations are disabled.
class AnimatedBackground extends StatefulWidget {
  const AnimatedBackground({super.key, required this.child, this.tint});

  final Widget child;

  /// Optional accent color, e.g. derived from the current weather.
  final Color? tint;

  @override
  State<AnimatedBackground> createState() => _AnimatedBackgroundState();
}

class _AnimatedBackgroundState extends State<AnimatedBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 24),
    );
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (!disableAnimations) {
      _controller.repeat();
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = widget.tint ?? scheme.primary;

    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: isDark
                  ? <Color>[
                      const Color(0xFF0F1318),
                      const Color(0xFF141B26),
                      const Color(0xFF101622),
                    ]
                  : <Color>[
                      const Color(0xFFF7F9FC),
                      const Color(0xFFEDF3FA),
                      const Color(0xFFF4F1FA),
                    ],
            ),
          ),
        ),
        RepaintBoundary(
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final t = _controller.value * 2 * math.pi;
              return CustomPaint(
                painter: _BlobPainter(
                  phase: t,
                  accent: accent,
                  secondary: scheme.tertiary,
                  isDark: isDark,
                ),
                size: Size.infinite,
              );
            },
          ),
        ),
        widget.child,
      ],
    );
  }
}

class _BlobPainter extends CustomPainter {
  const _BlobPainter({
    required this.phase,
    required this.accent,
    required this.secondary,
    required this.isDark,
  });

  final double phase;
  final Color accent;
  final Color secondary;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final shortest = math.min(size.width, size.height);
    final radius = shortest * 0.55;
    final alpha = isDark ? 0.20 : 0.16;

    final paintA = Paint()
      ..shader = RadialGradient(
        colors: <Color>[
          accent.withValues(alpha: alpha),
          accent.withValues(alpha: 0),
        ],
      ).createShader(Rect.fromCircle(radius: radius, center: Offset.zero));

    final centerA = Offset(
      size.width * (0.25 + 0.10 * math.sin(phase)),
      size.height * (0.18 + 0.08 * math.cos(phase * 0.8)),
    );
    canvas.drawCircle(centerA, radius, paintA);

    final paintB = Paint()
      ..shader = RadialGradient(
        colors: <Color>[
          secondary.withValues(alpha: alpha * 0.85),
          secondary.withValues(alpha: 0),
        ],
      ).createShader(Rect.fromCircle(radius: radius, center: Offset.zero));

    final centerB = Offset(
      size.width * (0.78 + 0.09 * math.cos(phase * 0.9)),
      size.height * (0.72 + 0.07 * math.sin(phase * 1.1)),
    );
    canvas.drawCircle(centerB, radius * 1.1, paintB);
  }

  @override
  bool shouldRepaint(_BlobPainter oldDelegate) =>
      oldDelegate.phase != phase ||
      oldDelegate.accent != accent ||
      oldDelegate.secondary != secondary ||
      oldDelegate.isDark != isDark;
}
