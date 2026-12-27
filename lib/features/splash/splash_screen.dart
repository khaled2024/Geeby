import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../core/l10n/geeby_strings.dart';
import '../../core/theme/geeby_theme.dart';

/// Expressive Apple-caliber Splash Screen:
/// Three floating financial nodes (InstaPay, Banks, Budget) gracefully converge
/// into Geeby's crystal-glass pocket, triggering a golden pulse & wordmark reveal.
class GeebySplashScreen extends StatefulWidget {
  const GeebySplashScreen({super.key, required this.onFinished});

  final VoidCallback onFinished;

  @override
  State<GeebySplashScreen> createState() => _GeebySplashScreenState();
}

class _GeebySplashScreenState extends State<GeebySplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    )..forward();

    _ctrl.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        widget.onFinished();
      }
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final s = GeebyStrings.of(context);
    final accent = isDark ? GeebyColors.mintGlow : GeebyColors.emeraldPrimary;

    return Scaffold(
      body: AnimatedBuilder(
        animation: _ctrl,
        builder: (context, _) {
          final t = _ctrl.value;

          // Phase 1: Converging nodes (0.0 -> 0.42)
          final converge = Curves.easeInOutCubic.transform(
            (t / 0.44).clamp(0.0, 1.0),
          );
          final nodeOpacity = t < 0.08
              ? (t / 0.08)
              : t < 0.36
                  ? 1.0
                  : (1.0 - ((t - 0.36) / 0.10)).clamp(0.0, 1.0);

          // Phase 2: Icon bloom + golden ripple (0.26 -> 0.65)
          final iconEnter = Curves.easeOutBack.transform(
            ((t - 0.24) / 0.34).clamp(0.0, 1.0),
          );
          final iconAlpha = ((t - 0.20) / 0.16).clamp(0.0, 1.0);
          final pulseWave = Curves.easeOutCubic.transform(
            ((t - 0.36) / 0.42).clamp(0.0, 1.0),
          );

          // Phase 3: Shimmer sweep across icon (0.48 -> 0.78)
          final shimmerT = ((t - 0.48) / 0.30).clamp(0.0, 1.0);

          // Phase 4: Typography + sparkline + privacy pill
          final titleT = Curves.easeOutCubic.transform(
            ((t - 0.42) / 0.24).clamp(0.0, 1.0),
          );
          final sparkT = Curves.easeInOutCubic.transform(
            ((t - 0.48) / 0.32).clamp(0.0, 1.0),
          );
          final badgeT = Curves.easeOutCubic.transform(
            ((t - 0.58) / 0.22).clamp(0.0, 1.0),
          );

          // Gentle floating idle breath after reveal
          final floatY = math.sin(t * math.pi * 2) * 3.5;

          // Soft exit fade-scale on the very last 10%
          final exitT = ((t - 0.90) / 0.10).clamp(0.0, 1.0);
          final exitOpacity = (1.0 - exitT).clamp(0.0, 1.0);

          return Opacity(
            opacity: exitOpacity,
            child: Container(
              width: double.infinity,
              height: double.infinity,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: isDark
                      ? const [
                          Color(0xFF0E1222),
                          Color(0xFF141A33),
                          Color(0xFF0B0E1A),
                        ]
                      : const [
                          Color(0xFFF6F7FF),
                          Color(0xFFFFFFFF),
                          Color(0xFFF2F4FF),
                        ],
                ),
              ),
              child: Stack(
                children: [
                  // Soft ambient pastel aurora halos
                  Positioned(
                    top: -100 + t * 30,
                    right: -90,
                    child: _SoftAuroraOrb(
                      size: 300,
                      color: const Color(0xFF5B6BFF)
                          .withValues(alpha: isDark ? 0.24 : 0.13),
                    ),
                  ),
                  Positioned(
                    bottom: -110 + t * 25,
                    left: -90,
                    child: _SoftAuroraOrb(
                      size: 320,
                      color: GeebyColors.sandGold
                          .withValues(alpha: isDark ? 0.18 : 0.14),
                    ),
                  ),

                  SafeArea(
                    child: SizedBox.expand(
                      child: Column(
                        children: [
                          const Spacer(flex: 3),

                          // ── Interactive Storytelling Hero Stage ──
                          SizedBox(
                            width: 260,
                            height: 210,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                // Expanding golden & indigo pulse rings
                                CustomPaint(
                                  size: const Size(260, 210),
                                  painter: _SplashOrbitPainter(
                                    converge: converge,
                                    pulseWave: pulseWave,
                                    accent: accent,
                                    isDark: isDark,
                                  ),
                                ),

                                // 3 Converging Financial Source Pills (InstaPay, Banks, Budget)
                                if (nodeOpacity > 0.01) ...[
                                  _ConvergingNode(
                                    angle: -math.pi * 0.82,
                                    distance: 108 * (1.0 - converge),
                                    opacity: nodeOpacity,
                                    scale: 1.0 - converge * 0.45,
                                    icon: CupertinoIcons.bolt_fill,
                                    color: const Color(0xFF4F5BFF),
                                    isDark: isDark,
                                  ),
                                  _ConvergingNode(
                                    angle: -math.pi * 0.18,
                                    distance: 108 * (1.0 - converge),
                                    opacity: nodeOpacity,
                                    scale: 1.0 - converge * 0.45,
                                    icon: CupertinoIcons.building_2_fill,
                                    color: GeebyColors.incomeDark,
                                    isDark: isDark,
                                  ),
                                  _ConvergingNode(
                                    angle: math.pi * 0.50,
                                    distance: 94 * (1.0 - converge),
                                    opacity: nodeOpacity,
                                    scale: 1.0 - converge * 0.45,
                                    icon: CupertinoIcons.chart_pie_fill,
                                    color: GeebyColors.sandGold,
                                    isDark: isDark,
                                  ),
                                ],

                                // Central Geeby Crystal-Glass Icon + Live Shimmer Sweep
                                Transform.translate(
                                  offset: Offset(0, floatY),
                                  child: Transform.scale(
                                    scale: (0.68 + 0.32 * iconEnter)
                                        .clamp(0.01, 1.2),
                                    child: Opacity(
                                      opacity: iconAlpha,
                                      child: Container(
                                        padding: const EdgeInsets.all(10),
                                        decoration: BoxDecoration(
                                          borderRadius:
                                              BorderRadius.circular(34),
                                          color: isDark
                                              ? Colors.white
                                                  .withValues(alpha: 0.10)
                                              : Colors.white
                                                  .withValues(alpha: 0.90),
                                          border: Border.all(
                                            color: isDark
                                                ? Colors.white
                                                    .withValues(alpha: 0.22)
                                                : const Color(0xFF4F5BFF)
                                                    .withValues(alpha: 0.16),
                                            width: 1.1,
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: const Color(0xFF4F5BFF)
                                                  .withValues(
                                                alpha: isDark ? 0.36 : 0.22,
                                              ),
                                              blurRadius: 34,
                                              offset: const Offset(0, 14),
                                            ),
                                          ],
                                        ),
                                        child: ClipRRect(
                                          borderRadius:
                                              BorderRadius.circular(24),
                                          child: Stack(
                                            children: [
                                              Image.asset(
                                                'assets/icon/geeby_icon.png',
                                                width: 96,
                                                height: 96,
                                                fit: BoxFit.cover,
                                              ),
                                              if (shimmerT > 0 && shimmerT < 1)
                                                Positioned.fill(
                                                  child: DecoratedBox(
                                                    decoration: BoxDecoration(
                                                      gradient: LinearGradient(
                                                        begin: Alignment(
                                                          -1.6 + shimmerT * 3.2,
                                                          -1.0,
                                                        ),
                                                        end: Alignment(
                                                          -0.6 + shimmerT * 3.2,
                                                          1.0,
                                                        ),
                                                        colors: [
                                                          Colors.white
                                                              .withValues(
                                                            alpha: 0.0,
                                                          ),
                                                          Colors.white
                                                              .withValues(
                                                            alpha: 0.45,
                                                          ),
                                                          Colors.white
                                                              .withValues(
                                                            alpha: 0.0,
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 12),

                          // ── Brand Wordmark Reveal ──
                          Opacity(
                            opacity: titleT,
                            child: Transform.translate(
                              offset: Offset(0, (1 - titleT) * 14),
                              child: Text(
                                s.appName,
                                style: TextStyle(
                                  color: isDark
                                      ? Colors.white
                                      : const Color(0xFF111528),
                                  fontSize: 38,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.6,
                                ),
                              ),
                            ),
                          ),

                          const SizedBox(height: 8),

                          // ── Self-Drawing Golden & Indigo Pulse Underline ──
                          SizedBox(
                            width: 148,
                            height: 24,
                            child: CustomPaint(
                              painter: _SplashSparklinePainter(
                                progress: sparkT,
                                accent: accent,
                              ),
                            ),
                          ),

                          const SizedBox(height: 12),

                          // ── Calm Tagline ──
                          Opacity(
                            opacity: badgeT,
                            child: Transform.translate(
                              offset: Offset(0, (1 - badgeT) * 10),
                              child: Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 28),
                                child: Text(
                                  s.isEnglish
                                      ? 'Your smart pocket for InstaPay & Banks'
                                      : 'خزنتك الذكية لمصاريف InstaPay والبنوك',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: (isDark
                                            ? Colors.white
                                            : const Color(0xFF111528))
                                        .withValues(alpha: 0.62),
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          ),

                          const Spacer(flex: 3),

                          // ── Frosted Local-Privacy Pill at Bottom ──
                          Opacity(
                            opacity: badgeT,
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 30),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(999),
                                child: BackdropFilter(
                                  filter:
                                      ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 7,
                                    ),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(999),
                                      color: accent.withValues(alpha: 0.10),
                                      border: Border.all(
                                        color: accent.withValues(alpha: 0.22),
                                        width: 0.8,
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          CupertinoIcons.lock_shield_fill,
                                          size: 13.5,
                                          color: accent,
                                        ),
                                        const SizedBox(width: 6),
                                        Text(
                                          s.isEnglish
                                              ? '100% Local & Private on Device'
                                              : 'خصوصية محلية 100% على جهازك',
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w700,
                                            color: accent,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ConvergingNode extends StatelessWidget {
  const _ConvergingNode({
    required this.angle,
    required this.distance,
    required this.opacity,
    required this.scale,
    required this.icon,
    required this.color,
    required this.isDark,
  });

  final double angle;
  final double distance;
  final double opacity;
  final double scale;
  final IconData icon;
  final Color color;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final dx = math.cos(angle) * distance;
    final dy = math.sin(angle) * distance;
    return Transform.translate(
      offset: Offset(dx, dy),
      child: Transform.scale(
        scale: scale.clamp(0.1, 1.0),
        child: Opacity(
          opacity: opacity,
          child: Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isDark
                  ? const Color(0xFF1F253E)
                  : Colors.white.withValues(alpha: 0.96),
              border: Border.all(
                color: color.withValues(alpha: 0.35),
                width: 1.1,
              ),
              boxShadow: [
                BoxShadow(
                  color: color.withValues(alpha: 0.24),
                  blurRadius: 14,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Icon(icon, size: 19, color: color),
          ),
        ),
      ),
    );
  }
}

class _SoftAuroraOrb extends StatelessWidget {
  const _SoftAuroraOrb({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [color, color.withValues(alpha: 0.0)],
        ),
      ),
    );
  }
}

class _SplashOrbitPainter extends CustomPainter {
  _SplashOrbitPainter({
    required this.converge,
    required this.pulseWave,
    required this.accent,
    required this.isDark,
  });

  final double converge;
  final double pulseWave;
  final Color accent;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);

    // Subtle orbit guide ring while nodes converge
    if (converge < 0.95) {
      final guideAlpha = (1.0 - converge) * (isDark ? 0.22 : 0.16);
      canvas.drawCircle(
        center,
        96 * (1.0 - converge * 0.55),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.1
          ..color = accent.withValues(alpha: guideAlpha),
      );
    }

    // Two calm expanding ripples once nodes hit the Geeby pocket
    if (pulseWave > 0) {
      final r1 = 54 + pulseWave * 68;
      final a1 = (1.0 - pulseWave) * (isDark ? 0.35 : 0.26);
      canvas.drawCircle(
        center,
        r1,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = GeebyColors.sandGold.withValues(alpha: a1),
      );

      final p2 = ((pulseWave - 0.18) / 0.82).clamp(0.0, 1.0);
      if (p2 > 0) {
        canvas.drawCircle(
          center,
          54 + p2 * 84,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2
            ..color = accent.withValues(alpha: (1.0 - p2) * 0.22),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _SplashOrbitPainter oldDelegate) =>
      oldDelegate.converge != converge || oldDelegate.pulseWave != pulseWave;
}

class _SplashSparklinePainter extends CustomPainter {
  _SplashSparklinePainter({
    required this.progress,
    required this.accent,
  });

  final double progress;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;

    final path = Path()
      ..moveTo(4, size.height * 0.72)
      ..cubicTo(
        size.width * 0.22,
        size.height * 0.80,
        size.width * 0.34,
        size.height * 0.28,
        size.width * 0.52,
        size.height * 0.54,
      )
      ..cubicTo(
        size.width * 0.68,
        size.height * 0.76,
        size.width * 0.82,
        size.height * 0.16,
        size.width - 6,
        size.height * 0.22,
      );

    final metric = path.computeMetrics().first;
    final currentLen = metric.length * progress;
    final subPath = metric.extractPath(0, currentLen);

    canvas.drawPath(
      subPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round
        ..shader = LinearGradient(
          colors: [accent, GeebyColors.sandGold],
        ).createShader(Offset.zero & size),
    );

    final tip = metric.getTangentForOffset(currentLen)?.position;
    if (tip != null) {
      canvas.drawCircle(
        tip,
        5.5,
        Paint()..color = GeebyColors.sandGold.withValues(alpha: 0.32),
      );
      canvas.drawCircle(tip, 3.0, Paint()..color = GeebyColors.sandGold);
    }
  }

  @override
  bool shouldRepaint(covariant _SplashSparklinePainter oldDelegate) =>
      oldDelegate.progress != progress;
}
