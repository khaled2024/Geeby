part of '../geeby_animated_scenes.dart';

class AppleCardAmbientShimmer extends StatefulWidget {
  const AppleCardAmbientShimmer({
    super.key,
    required this.child,
    this.borderRadius = 28,
  });

  final Widget child;
  final double borderRadius;

  @override
  State<AppleCardAmbientShimmer> createState() =>
      _AppleCardAmbientShimmerState();
}

class _AppleCardAmbientShimmerState extends State<AppleCardAmbientShimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 5200),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(widget.borderRadius),
      child: Stack(
        children: [
          widget.child,
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _ctrl,
                builder: (context, _) {
                  // Sweep gently across during the first 35% of the cycle, then rest calmly
                  final v = _ctrl.value;
                  if (v > 0.36) return const SizedBox.shrink();
                  final progress = v / 0.36;
                  final slide = -1.4 + progress * 2.8;
                  return FractionallySizedBox(
                    widthFactor: 1.0,
                    heightFactor: 1.0,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment(slide - 0.55, -0.8),
                          end: Alignment(slide + 0.55, 0.8),
                          colors: [
                            Colors.white.withValues(alpha: 0.0),
                            Colors.white.withValues(alpha: 0.11),
                            Colors.white.withValues(alpha: 0.0),
                          ],
                          stops: const [0.0, 0.5, 1.0],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Silky iOS tactile spring press wrapper for cards & quick-action buttons.
class GeebySpringTap extends StatefulWidget {
  const GeebySpringTap({
    super.key,
    required this.child,
    required this.onTap,
    this.scaleDown = 0.94,
    this.haptic = true,
  });

  final Widget child;
  final VoidCallback onTap;
  final double scaleDown;
  final bool haptic;

  @override
  State<GeebySpringTap> createState() => _GeebySpringTapState();
}

class _GeebySpringTapState extends State<GeebySpringTap> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _down = true),
      onTapUp: (_) => setState(() => _down = false),
      onTapCancel: () => setState(() => _down = false),
      onTap: () {
        if (widget.haptic) HapticFeedback.selectionClick();
        widget.onTap();
      },
      child: AnimatedScale(
        scale: _down ? widget.scaleDown : 1.0,
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}

/// Lightweight, calm golden & indigo sparkle celebration burst overlay.
class GeebyCelebrationOverlay {
  GeebyCelebrationOverlay._();

  static void show(BuildContext context) {
    final overlay = Overlay.maybeOf(context);
    if (overlay == null) return;

    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => _SparkleBurstOverlay(
        onDone: () {
          if (entry.mounted) entry.remove();
        },
      ),
    );
    overlay.insert(entry);
  }
}

class _SparkleBurstOverlay extends StatefulWidget {
  const _SparkleBurstOverlay({required this.onDone});

  final VoidCallback onDone;

  @override
  State<_SparkleBurstOverlay> createState() => _SparkleBurstOverlayState();
}

class _SparkleBurstOverlayState extends State<_SparkleBurstOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final List<_SparkleParticle> _particles;

  @override
  void initState() {
    super.initState();
    final rng = math.Random();
    const palette = [
      GeebyColors.sandGold,
      GeebyColors.emeraldPrimary,
      GeebyColors.mintGlow,
      GeebyColors.incomeDark,
    ];
    _particles = List.generate(22, (i) {
      final angle = (i / 22) * math.pi * 2 + (rng.nextDouble() - 0.5) * 0.25;
      return _SparkleParticle(
        angle: angle,
        distance: 58 + rng.nextDouble() * 88,
        radius: 2.8 + rng.nextDouble() * 3.4,
        color: palette[i % palette.length],
      );
    });
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
    )
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          widget.onDone();
        }
      })
      ..forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (context, _) {
          return CustomPaint(
            size: MediaQuery.of(context).size,
            painter: _SparkleBurstPainter(
              progress: Curves.easeOutCubic.transform(_ctrl.value),
              fade: (1.0 - Curves.easeIn.transform(_ctrl.value)).clamp(0.0, 1.0),
              particles: _particles,
            ),
          );
        },
      ),
    );
  }
}

class _SparkleParticle {
  const _SparkleParticle({
    required this.angle,
    required this.distance,
    required this.radius,
    required this.color,
  });

  final double angle;
  final double distance;
  final double radius;
  final Color color;
}

class _SparkleBurstPainter extends CustomPainter {
  _SparkleBurstPainter({
    required this.progress,
    required this.fade,
    required this.particles,
  });

  final double progress;
  final double fade;
  final List<_SparkleParticle> particles;

  @override
  void paint(Canvas canvas, Size size) {
    final origin = Offset(size.width / 2, size.height * 0.36);
    for (final p in particles) {
      final dist = p.distance * progress;
      final gravity = 28 * progress * progress;
      final pos = origin +
          Offset(
            math.cos(p.angle) * dist,
            math.sin(p.angle) * dist + gravity,
          );
      canvas.drawCircle(
        pos,
        p.radius * (0.6 + 0.4 * fade),
        Paint()..color = p.color.withValues(alpha: fade * 0.9),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SparkleBurstPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
