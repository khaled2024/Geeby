import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/geeby_theme.dart';

enum GeebySceneKind {
  walletPulse,
  calendarBell,
  savingsCoins,
  tripPlane,
  chartWave,
  debtsSplit,
  smartRules,
}

/// Calm, 60fps vector animated illustration for empty states & hero accents.
/// Adapts automatically to Light & Dark mode with Geeby's Indigo + Gold palette.
class GeebyAnimatedScene extends StatefulWidget {
  const GeebyAnimatedScene({
    super.key,
    required this.kind,
    this.size = 112,
  });

  final GeebySceneKind kind;
  final double size;

  @override
  State<GeebyAnimatedScene> createState() => _GeebyAnimatedSceneState();
}

class _GeebyAnimatedSceneState extends State<GeebyAnimatedScene>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3400),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary =
        isDark ? GeebyColors.mintGlow : GeebyColors.emeraldPrimary;
    const gold = GeebyColors.sandGold;

    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (context, _) {
          final t = _ctrl.value;
          final bob = math.sin(t * math.pi * 2) * 4.5;

          return CustomPaint(
            painter: _GeebyScenePainter(
              kind: widget.kind,
              t: t,
              bob: bob,
              primary: primary,
              gold: gold,
              isDark: isDark,
            ),
          );
        },
      ),
    );
  }
}

class _GeebyScenePainter extends CustomPainter {
  _GeebyScenePainter({
    required this.kind,
    required this.t,
    required this.bob,
    required this.primary,
    required this.gold,
    required this.isDark,
  });

  final GeebySceneKind kind;
  final double t;
  final double bob;
  final Color primary;
  final Color gold;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);

    switch (kind) {
      case GeebySceneKind.walletPulse:
        // Handcrafted layered Crystal-Glass Pocket + Golden Card + Live Pulse Wave
        final w = size.width;
        final h = size.height;

        // 1. Soft breathing ambient indigo-gold glow behind pocket
        final glowScale = 0.92 + math.sin(t * math.pi * 2) * 0.08;
        canvas.drawCircle(
          center + const Offset(0, 4),
          w * 0.44 * glowScale,
          Paint()
            ..shader = RadialGradient(
              colors: [
                primary.withValues(alpha: isDark ? 0.28 : 0.16),
                gold.withValues(alpha: isDark ? 0.10 : 0.07),
                Colors.transparent,
              ],
              stops: const [0.0, 0.55, 1.0],
            ).createShader(Rect.fromCircle(center: center, radius: w * 0.46)),
        );

        // 2. Subtle expanding radar ring (live listening for InstaPay / Bank SMS)
        final ringPhase = t;
        canvas.drawCircle(
          center + const Offset(0, 2),
          w * (0.30 + ringPhase * 0.22),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2
            ..color = primary.withValues(
              alpha: (1.0 - ringPhase) * (isDark ? 0.26 : 0.18),
            ),
        );

        // 3. Back Indigo Card peeking & gently floating
        final backCardLift = math.sin(t * math.pi * 2 + 0.6) * 3.0;
        final backCardRect = RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: center + Offset(-5, -13 + backCardLift),
            width: w * 0.54,
            height: h * 0.34,
          ),
          const Radius.circular(11),
        );
        canvas.save();
        canvas.translate(center.dx, center.dy);
        canvas.rotate(-0.08);
        canvas.translate(-center.dx, -center.dy);
        canvas.drawRRect(
          backCardRect,
          Paint()
            ..shader = const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF1D2133), Color(0xFF111420)],
            ).createShader(backCardRect.outerRect),
        );
        canvas.restore();

        // 4. Middle Radiant Gold Card gently gliding in the pocket
        final goldCardLift = math.sin(t * math.pi * 2) * 4.0;
        final goldCardRect = RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: center + Offset(3, -8 + goldCardLift),
            width: w * 0.56,
            height: h * 0.35,
          ),
          const Radius.circular(11),
        );
        canvas.save();
        canvas.translate(center.dx, center.dy);
        canvas.rotate(0.05);
        canvas.translate(-center.dx, -center.dy);
        canvas.drawRRect(
          goldCardRect,
          Paint()
            ..shader = const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFFFE08A), Color(0xFFF5B74F), Color(0xFFD9932B)],
            ).createShader(goldCardRect.outerRect),
        );
        // Mini card chip detail
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(
              goldCardRect.left + 9,
              goldCardRect.top + 8,
              11,
              8,
            ),
            const Radius.circular(2.5),
          ),
          Paint()..color = Colors.white.withValues(alpha: 0.45),
        );
        canvas.restore();

        // 5. Front Frosted Crystal-Glass Pocket (matching Geeby's signature icon)
        final pocketBob = math.sin(t * math.pi * 2) * 2.2;
        final pocketRect = RRect.fromRectAndCorners(
          Rect.fromCenter(
            center: center + Offset(0, 12 + pocketBob),
            width: w * 0.66,
            height: h * 0.42,
          ),
          topLeft: const Radius.circular(10),
          topRight: const Radius.circular(10),
          bottomLeft: const Radius.circular(18),
          bottomRight: const Radius.circular(18),
        );
        // Pocket shadow
        canvas.drawRRect(
          pocketRect.shift(const Offset(0, 6)),
          Paint()
            ..color = primary.withValues(alpha: isDark ? 0.30 : 0.18)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
        );
        // Pocket translucent glass fill
        canvas.drawRRect(
          pocketRect,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: isDark
                  ? [
                      const Color(0xFF18A979).withValues(alpha: 0.72),
                      const Color(0xFF0F8A5F).withValues(alpha: 0.90),
                    ]
                  : [
                      const Color(0xFF18A979).withValues(alpha: 0.85),
                      const Color(0xFF0F8A5F).withValues(alpha: 0.96),
                    ],
            ).createShader(pocketRect.outerRect),
        );
        // Bright specular glass rim on pocket
        canvas.drawRRect(
          pocketRect,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2
            ..color = Colors.white.withValues(alpha: 0.55),
        );

        // 6. Live glowing golden pulse wave across the front pocket
        final pr = pocketRect.outerRect;
        final wavePath = Path();
        final startX = pr.left + 12;
        final endX = pr.right - 12;
        final baseY = pr.center.dy + 3;
        for (double x = startX; x <= endX; x += 2) {
          final nx = (x - startX) / (endX - startX);
          final y = baseY -
              math.sin(nx * math.pi * 2.2 - t * math.pi * 2) * 5.5 -
              nx * 4.0;
          if (x == startX) {
            wavePath.moveTo(x, y);
          } else {
            wavePath.lineTo(x, y);
          }
        }
        canvas.drawPath(
          wavePath,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.4
            ..strokeCap = StrokeCap.round
            ..color = const Color(0xFFFFE29A),
        );

        // 7. Two subtle floating golden stars around the pocket
        for (int i = 0; i < 2; i++) {
          final phase = (t + i * 0.5) % 1.0;
          final starAlpha = math.sin(phase * math.pi).clamp(0.0, 1.0);
          final sx = i == 0 ? pr.right + 7 : pr.left - 8;
          final sy = (i == 0 ? pr.top - 10 : pr.top + 4) - phase * 10;
          canvas.drawCircle(
            Offset(sx, sy),
            i == 0 ? 3.2 : 2.3,
            Paint()..color = gold.withValues(alpha: starAlpha * 0.9),
          );
        }
        break;

      case GeebySceneKind.calendarBell:
        // Layered 3D Glass Calendar Card + Pulsing Golden Due-Date + Swinging Bell Badge
        final w = size.width;
        final h = size.height;
        final floatY = math.sin(t * math.pi * 2) * 3.0;

        // Ambient violet-indigo aura
        canvas.drawCircle(
          center,
          w * 0.44,
          Paint()
            ..shader = RadialGradient(
              colors: [
                const Color(0xFFB583FF).withValues(alpha: isDark ? 0.24 : 0.16),
                primary.withValues(alpha: isDark ? 0.10 : 0.06),
                Colors.transparent,
              ],
            ).createShader(Rect.fromCircle(center: center, radius: w * 0.46)),
        );

        // Soft back tilted receipt shadow card
        final backRect = RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: center + Offset(-6, 3 + floatY * 0.6),
            width: w * 0.56,
            height: h * 0.54,
          ),
          const Radius.circular(16),
        );
        canvas.save();
        canvas.translate(center.dx, center.dy);
        canvas.rotate(-0.09);
        canvas.translate(-center.dx, -center.dy);
        canvas.drawRRect(
          backRect,
          Paint()
            ..color = primary.withValues(alpha: isDark ? 0.24 : 0.14),
        );
        canvas.restore();

        // Main frosted glass calendar body
        final calRect = RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: center + Offset(0, 3 + floatY),
            width: w * 0.58,
            height: h * 0.56,
          ),
          const Radius.circular(16),
        );
        canvas.drawRRect(
          calRect.shift(const Offset(0, 6)),
          Paint()
            ..color = primary.withValues(alpha: isDark ? 0.25 : 0.14)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
        );
        canvas.drawRRect(
          calRect,
          Paint()
            ..color = isDark
                ? const Color(0xFF1F243D).withValues(alpha: 0.94)
                : Colors.white.withValues(alpha: 0.96),
        );
        canvas.drawRRect(
          calRect,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.1
            ..color = isDark
                ? Colors.white.withValues(alpha: 0.18)
                : primary.withValues(alpha: 0.18),
        );

        // Indigo calendar top header band
        final cr = calRect.outerRect;
        final headerRect = RRect.fromRectAndCorners(
          Rect.fromLTWH(cr.left, cr.top, cr.width, cr.height * 0.30),
          topLeft: const Radius.circular(16),
          topRight: const Radius.circular(16),
        );
        canvas.drawRRect(
          headerRect,
          Paint()
            ..shader = const LinearGradient(
              colors: [Color(0xFF18A979), Color(0xFF0F8A5F)],
            ).createShader(headerRect.outerRect),
        );

        // Two metallic calendar rings
        for (final rx in [cr.left + cr.width * 0.28, cr.right - cr.width * 0.28]) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromCenter(
                center: Offset(rx, cr.top),
                width: 5.5,
                height: 11,
              ),
              const Radius.circular(3),
            ),
            Paint()..color = isDark ? Colors.white70 : const Color(0xFF2B3154),
          );
        }

        // 3x2 calendar grid dots with one pulsing golden due-date cell
        final gridTop = cr.top + cr.height * 0.48;
        final duePulse = 0.85 + math.sin(t * math.pi * 4) * 0.20;
        for (int row = 0; row < 2; row++) {
          for (int col = 0; col < 3; col++) {
            final dx = cr.left + cr.width * (0.24 + col * 0.26);
            final dy = gridTop + row * 14.0;
            final isDue = row == 1 && col == 1;
            if (isDue) {
              canvas.drawCircle(
                Offset(dx, dy),
                6.0 * duePulse,
                Paint()..color = gold.withValues(alpha: 0.28),
              );
              canvas.drawCircle(
                Offset(dx, dy),
                4.2,
                Paint()..color = gold,
              );
            } else {
              canvas.drawCircle(
                Offset(dx, dy),
                3.0,
                Paint()
                  ..color = (isDark ? Colors.white : const Color(0xFF3E4668))
                      .withValues(alpha: 0.22),
              );
            }
          }
        }

        // Floating golden notification badge perched on top-right corner
        final badgeCenter = Offset(cr.right - 2, cr.top + 2);
        final bellSwing = math.sin(t * math.pi * 4) * 0.16;
        canvas.drawCircle(
          badgeCenter,
          12.5,
          Paint()
            ..shader = const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFFFE08A), Color(0xFFF5B74F)],
            ).createShader(Rect.fromCircle(center: badgeCenter, radius: 13)),
        );
        // Mini bell silhouette inside badge
        canvas.save();
        canvas.translate(badgeCenter.dx, badgeCenter.dy);
        canvas.rotate(bellSwing);
        final bellPath = Path()
          ..moveTo(0, -5.5)
          ..quadraticBezierTo(5, -5, 5, 1)
          ..lineTo(6.2, 3.5)
          ..lineTo(-6.2, 3.5)
          ..lineTo(-5, 1)
          ..quadraticBezierTo(-5, -5, 0, -5.5);
        canvas.drawPath(bellPath, Paint()..color = Colors.white);
        canvas.drawCircle(const Offset(0, 4.8), 1.6, Paint()..color = Colors.white);
        canvas.restore();
        break;

      case GeebySceneKind.savingsCoins:
        // Crystal Glass Savings Vault Capsule + Stacked Gold Coins + Dropping Coin
        final w = size.width;
        final h = size.height;

        // Warm golden aura
        canvas.drawCircle(
          center + const Offset(0, 4),
          w * 0.44,
          Paint()
            ..shader = RadialGradient(
              colors: [
                gold.withValues(alpha: isDark ? 0.26 : 0.20),
                primary.withValues(alpha: isDark ? 0.10 : 0.05),
                Colors.transparent,
              ],
            ).createShader(Rect.fromCircle(center: center, radius: w * 0.46)),
        );

        // Dropping gleaming gold coin descending into top slot
        final dropPhase = t;
        final coinY = center.dy - 36 + Curves.easeInCubic.transform(dropPhase) * 26;
        final coinAlpha = math.sin(dropPhase * math.pi).clamp(0.0, 1.0);
        canvas.drawCircle(
          Offset(center.dx, coinY),
          8.5,
          Paint()
            ..shader = const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFFFE8A3), Color(0xFFF5B74F), Color(0xFFD18A22)],
            ).createShader(
              Rect.fromCircle(center: Offset(center.dx, coinY), radius: 8.5),
            )
            ..color = gold.withValues(alpha: coinAlpha),
        );
        canvas.drawCircle(
          Offset(center.dx, coinY),
          4.5,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2
            ..color = Colors.white.withValues(alpha: coinAlpha * 0.7),
        );

        // Frosted glass savings jar body
        final jarBob = math.sin(t * math.pi * 2) * 2.0;
        final jarRect = RRect.fromRectAndCorners(
          Rect.fromCenter(
            center: center + Offset(0, 12 + jarBob),
            width: w * 0.56,
            height: h * 0.48,
          ),
          topLeft: const Radius.circular(14),
          topRight: const Radius.circular(14),
          bottomLeft: const Radius.circular(22),
          bottomRight: const Radius.circular(22),
        );
        final jr = jarRect.outerRect;

        // Soft jar shadow
        canvas.drawRRect(
          jarRect.shift(const Offset(0, 6)),
          Paint()
            ..color = gold.withValues(alpha: isDark ? 0.24 : 0.18)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
        );

        // Glass jar fill
        canvas.drawRRect(
          jarRect,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: isDark
                  ? [
                      Colors.white.withValues(alpha: 0.16),
                      const Color(0xFF282E58).withValues(alpha: 0.65),
                    ]
                  : [
                      Colors.white.withValues(alpha: 0.94),
                      const Color(0xFFF3F4FF).withValues(alpha: 0.90),
                    ],
            ).createShader(jr),
        );

        // Golden stacked coins nestled inside the bottom of the jar
        for (int i = 0; i < 3; i++) {
          final cy = jr.bottom - 10 - i * 7.5;
          final cw = jr.width * (0.64 - i * 0.04);
          canvas.drawOval(
            Rect.fromCenter(center: Offset(center.dx, cy), width: cw, height: 9.5),
            Paint()
              ..shader = const LinearGradient(
                colors: [Color(0xFFFFE08A), Color(0xFFF5B74F), Color(0xFFD9932B)],
              ).createShader(
                Rect.fromCenter(center: Offset(center.dx, cy), width: cw, height: 9.5),
              ),
          );
          canvas.drawOval(
            Rect.fromCenter(center: Offset(center.dx, cy - 1), width: cw * 0.72, height: 4.5),
            Paint()..color = Colors.white.withValues(alpha: 0.35),
          );
        }

        // Jar metallic lid rim
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset(center.dx, jr.top),
              width: jr.width * 0.78,
              height: 7.5,
            ),
            const Radius.circular(4),
          ),
          Paint()
            ..shader = const LinearGradient(
              colors: [Color(0xFF18A979), Color(0xFF0F8A5F)],
            ).createShader(
              Rect.fromCenter(
                center: Offset(center.dx, jr.top),
                width: jr.width * 0.78,
                height: 7.5,
              ),
            ),
        );

        // Bright glass border & side specular streak
        canvas.drawRRect(
          jarRect,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2
            ..color = isDark
                ? Colors.white.withValues(alpha: 0.28)
                : gold.withValues(alpha: 0.42),
        );

        // Floating golden sparkles around jar
        for (int i = 0; i < 2; i++) {
          final sp = (t + i * 0.5) % 1.0;
          final alpha = math.sin(sp * math.pi).clamp(0.0, 1.0);
          final sx = i == 0 ? jr.right + 8 : jr.left - 8;
          final sy = (i == 0 ? jr.top + 8 : jr.center.dy) - sp * 12;
          canvas.drawCircle(
            Offset(sx, sy),
            i == 0 ? 3.4 : 2.5,
            Paint()..color = gold.withValues(alpha: alpha * 0.9),
          );
        }
        break;

      case GeebySceneKind.tripPlane:
        // Tilted Frosted Boarding Pass Ticket + Curved Flight Path + Gliding Vector Jet
        final w = size.width;
        final h = size.height;
        final floatY = math.sin(t * math.pi * 2) * 2.5;

        // Sky-cyan + indigo soft radial glow
        canvas.drawCircle(
          center,
          w * 0.44,
          Paint()
            ..shader = RadialGradient(
              colors: [
                const Color(0xFF00B4D8).withValues(alpha: isDark ? 0.24 : 0.16),
                primary.withValues(alpha: isDark ? 0.10 : 0.06),
                Colors.transparent,
              ],
            ).createShader(Rect.fromCircle(center: center, radius: w * 0.46)),
        );

        // Frosted Boarding Pass Card tilted gently
        final ticketRect = RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: center + Offset(0, 6 + floatY),
            width: w * 0.64,
            height: h * 0.38,
          ),
          const Radius.circular(14),
        );
        canvas.save();
        canvas.translate(center.dx, center.dy + 6);
        canvas.rotate(-0.07);
        canvas.translate(-center.dx, -(center.dy + 6));

        canvas.drawRRect(
          ticketRect.shift(const Offset(0, 6)),
          Paint()
            ..color = const Color(0xFF00B4D8).withValues(alpha: 0.18)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
        );
        canvas.drawRRect(
          ticketRect,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: isDark
                  ? [
                      const Color(0xFF222A45),
                      const Color(0xFF192038),
                    ]
                  : [
                      Colors.white.withValues(alpha: 0.98),
                      const Color(0xFFF0F8FF),
                    ],
            ).createShader(ticketRect.outerRect),
        );
        canvas.drawRRect(
          ticketRect,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.1
            ..color = const Color(0xFF00B4D8).withValues(alpha: 0.35),
        );

        // Ticket accent stripe + stub dotted line + mini bars
        final tr = ticketRect.outerRect;
        canvas.drawRRect(
          RRect.fromRectAndCorners(
            Rect.fromLTWH(tr.left, tr.top, 10, tr.height),
            topLeft: const Radius.circular(14),
            bottomLeft: const Radius.circular(14),
          ),
          Paint()..color = const Color(0xFF00B4D8),
        );
        // Stub dotted vertical divider
        final stubX = tr.right - tr.width * 0.30;
        for (double y = tr.top + 6; y < tr.bottom - 5; y += 6) {
          canvas.drawCircle(
            Offset(stubX, y),
            1.1,
            Paint()
              ..color = (isDark ? Colors.white : GeebyColors.emeraldPrimary)
                  .withValues(alpha: 0.24),
          );
        }
        // Decorative ticket lines
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(tr.left + 18, tr.top + 11, 26, 5),
            const Radius.circular(3),
          ),
          Paint()..color = primary.withValues(alpha: 0.65),
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(tr.left + 18, tr.top + 21, 18, 4),
            const Radius.circular(3),
          ),
          Paint()
            ..color = (isDark ? Colors.white : const Color(0xFF3E4668))
                .withValues(alpha: 0.22),
        );
        // Golden destination dot on stub
        canvas.drawCircle(
          Offset(stubX + (tr.right - stubX) / 2, tr.center.dy),
          5.0,
          Paint()..color = gold,
        );
        canvas.restore();

        // Smooth curved dashed flight arc above the ticket
        final arcStart = Offset(w * 0.14, h * 0.34);
        final arcCtrl = Offset(w * 0.50, h * 0.04);
        final arcEnd = Offset(w * 0.86, h * 0.30);
        const segs = 18;
        for (int i = 0; i <= segs; i++) {
          final u = i / segs;
          final p = _quadBezier(arcStart, arcCtrl, arcEnd, u);
          canvas.drawCircle(
            p,
            1.4,
            Paint()..color = gold.withValues(alpha: isDark ? 0.55 : 0.65),
          );
        }

        // Gliding sleek vector airplane following the Bezier arc + tangent rotation
        final planePos = _quadBezier(arcStart, arcCtrl, arcEnd, t);
        final aheadPos =
            _quadBezier(arcStart, arcCtrl, arcEnd, (t + 0.03).clamp(0.0, 1.0));
        final heading =
            math.atan2(aheadPos.dy - planePos.dy, aheadPos.dx - planePos.dx);
        final planeAlpha = math.sin(t * math.pi).clamp(0.15, 1.0);

        canvas.save();
        canvas.translate(planePos.dx, planePos.dy);
        canvas.rotate(heading);
        final planePath = Path()
          ..moveTo(9, 0)
          ..lineTo(-7, -6.5)
          ..lineTo(-3.5, 0)
          ..lineTo(-7, 6.5)
          ..close();
        canvas.drawPath(
          planePath,
          Paint()..color = gold.withValues(alpha: planeAlpha),
        );
        canvas.restore();
        break;

      case GeebySceneKind.chartWave:
        // Layered Frosted Mini-Dashboard Card + Breathing Glass Bars + Glowing Spline
        final w = size.width;
        final h = size.height;
        final floatY = math.sin(t * math.pi * 2) * 2.5;

        // Soft indigo ambient glow
        canvas.drawCircle(
          center,
          w * 0.44,
          Paint()
            ..shader = RadialGradient(
              colors: [
                primary.withValues(alpha: isDark ? 0.24 : 0.14),
                gold.withValues(alpha: isDark ? 0.08 : 0.06),
                Colors.transparent,
              ],
            ).createShader(Rect.fromCircle(center: center, radius: w * 0.46)),
        );

        // Frosted analytics card
        final cardRect = RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: center + Offset(0, floatY),
            width: w * 0.68,
            height: h * 0.54,
          ),
          const Radius.circular(18),
        );
        final cr = cardRect.outerRect;
        canvas.drawRRect(
          cardRect.shift(const Offset(0, 6)),
          Paint()
            ..color = primary.withValues(alpha: isDark ? 0.24 : 0.14)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
        );
        canvas.drawRRect(
          cardRect,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: isDark
                  ? [
                      const Color(0xFF232946),
                      const Color(0xFF171C32),
                    ]
                  : [
                      Colors.white.withValues(alpha: 0.96),
                      const Color(0xFFF3F5FF),
                    ],
            ).createShader(cr),
        );
        canvas.drawRRect(
          cardRect,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.1
            ..color = isDark
                ? Colors.white.withValues(alpha: 0.16)
                : primary.withValues(alpha: 0.18),
        );

        // 4 softly breathing rounded bars (4th bar highlighted in Radiant Gold)
        final baseHeights = [0.34, 0.52, 0.42, 0.72];
        final barWidth = 8.5;
        final barBottom = cr.bottom - 11;
        final maxBarH = cr.height * 0.60;
        final barPeaks = <Offset>[];

        for (int i = 0; i < 4; i++) {
          final bx = cr.left + cr.width * (0.20 + i * 0.20);
          final wave = math.sin(t * math.pi * 2 - i * 0.7) * 0.12;
          final bh = (maxBarH * (baseHeights[i] + wave)).clamp(8.0, maxBarH);
          final isPeak = i == 3;
          final barRRect = RRect.fromRectAndRadius(
            Rect.fromLTRB(
              bx - barWidth / 2,
              barBottom - bh,
              bx + barWidth / 2,
              barBottom,
            ),
            const Radius.circular(4.5),
          );
          canvas.drawRRect(
            barRRect,
            Paint()
              ..shader = LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: isPeak
                    ? const [Color(0xFFFFE08A), Color(0xFFF5B74F)]
                    : [
                        primary.withValues(alpha: 0.85),
                        primary.withValues(alpha: 0.35),
                      ],
              ).createShader(barRRect.outerRect),
          );
          barPeaks.add(Offset(bx, barBottom - bh - 5));
        }

        // Smooth glowing trend line connecting the breathing bar peaks
        final trendPath = Path()..moveTo(barPeaks.first.dx, barPeaks.first.dy);
        for (int i = 0; i < barPeaks.length - 1; i++) {
          final p0 = barPeaks[i];
          final p1 = barPeaks[i + 1];
          final midX = (p0.dx + p1.dx) / 2;
          trendPath.cubicTo(midX, p0.dy, midX, p1.dy, p1.dx, p1.dy);
        }
        canvas.drawPath(
          trendPath,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.0
            ..strokeCap = StrokeCap.round
            ..color = isDark ? const Color(0xFFFFE29A) : primary,
        );

        // Live pulsing dot on the latest peak
        final lastPeak = barPeaks.last;
        final dotPulse = 1.0 + math.sin(t * math.pi * 4) * 0.25;
        canvas.drawCircle(
          lastPeak,
          5.5 * dotPulse,
          Paint()..color = gold.withValues(alpha: 0.30),
        );
        canvas.drawCircle(lastPeak, 3.0, Paint()..color = gold);
        break;

      case GeebySceneKind.debtsSplit:
        // Two floating frosted person cards exchanging a glowing golden coin along dual arcs
        final w = size.width;
        final h = size.height;
        final leftBob = math.sin(t * math.pi * 2) * 3.0;
        final rightBob = -leftBob;

        // Soft emerald + indigo split aura
        canvas.drawCircle(
          center,
          w * 0.44,
          Paint()
            ..shader = RadialGradient(
              colors: [
                GeebyColors.incomeDark.withValues(alpha: isDark ? 0.22 : 0.14),
                primary.withValues(alpha: isDark ? 0.12 : 0.08),
                Colors.transparent,
              ],
            ).createShader(Rect.fromCircle(center: center, radius: w * 0.46)),
        );

        // Dual curved transfer arcs connecting left & right cards
        final pLeft = Offset(w * 0.27, center.dy);
        final pRight = Offset(w * 0.73, center.dy);
        final topCtrl = Offset(center.dx, h * 0.14);
        final botCtrl = Offset(center.dx, h * 0.86);

        const segs = 14;
        for (int i = 1; i < segs; i++) {
          final u = i / segs;
          final tp = _quadBezier(pLeft, topCtrl, pRight, u);
          final bp = _quadBezier(pRight, botCtrl, pLeft, u);
          canvas.drawCircle(
            tp,
            1.3,
            Paint()
              ..color = GeebyColors.incomeDark
                  .withValues(alpha: isDark ? 0.45 : 0.55),
          );
          canvas.drawCircle(
            bp,
            1.3,
            Paint()..color = primary.withValues(alpha: isDark ? 0.42 : 0.38),
          );
        }

        // Gliding golden transfer coin along top arc + indigo spark along bottom arc
        final coinPos = _quadBezier(pLeft, topCtrl, pRight, t);
        canvas.drawCircle(
          coinPos,
          5.8,
          Paint()
            ..shader = const LinearGradient(
              colors: [Color(0xFFFFE08A), Color(0xFFF5B74F)],
            ).createShader(Rect.fromCircle(center: coinPos, radius: 6)),
        );
        canvas.drawCircle(
          coinPos,
          2.2,
          Paint()..color = Colors.white.withValues(alpha: 0.75),
        );

        final sparkPos = _quadBezier(pRight, botCtrl, pLeft, (t + 0.5) % 1.0);
        canvas.drawCircle(
          sparkPos,
          3.8,
          Paint()..color = primary.withValues(alpha: 0.85),
        );

        // Helper to draw each frosted avatar pill card
        void drawPersonPill(Offset pos, Color tint) {
          final rect = RRect.fromRectAndRadius(
            Rect.fromCenter(center: pos, width: w * 0.34, height: h * 0.40),
            const Radius.circular(14),
          );
          canvas.drawRRect(
            rect.shift(const Offset(0, 5)),
            Paint()
              ..color = tint.withValues(alpha: isDark ? 0.24 : 0.16)
              ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
          );
          canvas.drawRRect(
            rect,
            Paint()
              ..color = isDark
                  ? const Color(0xFF1F253E).withValues(alpha: 0.95)
                  : Colors.white.withValues(alpha: 0.96),
          );
          canvas.drawRRect(
            rect,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.1
              ..color = tint.withValues(alpha: 0.40),
          );
          // Mini person head + shoulders silhouette
          canvas.drawCircle(
            pos + const Offset(0, -6),
            6.0,
            Paint()..color = tint,
          );
          canvas.drawRRect(
            RRect.fromRectAndCorners(
              Rect.fromCenter(
                center: pos + const Offset(0, 8),
                width: 19,
                height: 10,
              ),
              topLeft: const Radius.circular(8),
              topRight: const Radius.circular(8),
              bottomLeft: const Radius.circular(3),
              bottomRight: const Radius.circular(3),
            ),
            Paint()..color = tint.withValues(alpha: 0.65),
          );
        }

        drawPersonPill(
          Offset(w * 0.27, center.dy + leftBob),
          GeebyColors.incomeDark,
        );
        drawPersonPill(
          Offset(w * 0.73, center.dy + rightBob),
          primary,
        );
        break;

      case GeebySceneKind.smartRules:
        // Frosted Smart Routing Hub: incoming signal -> central crystal prism -> 2 category tags
        final w = size.width;
        final h = size.height;
        final pulse = 0.92 + math.sin(t * math.pi * 2) * 0.08;

        // Soft violet + gold ambient halo
        canvas.drawCircle(
          center,
          w * 0.44 * pulse,
          Paint()
            ..shader = RadialGradient(
              colors: [
                const Color(0xFF9B5DE5).withValues(alpha: isDark ? 0.26 : 0.16),
                primary.withValues(alpha: isDark ? 0.12 : 0.07),
                Colors.transparent,
              ],
            ).createShader(Rect.fromCircle(center: center, radius: w * 0.46)),
        );

        // Incoming left path -> center -> branching right paths (top & bottom)
        final inStart = Offset(w * 0.12, center.dy);
        final outTop = Offset(w * 0.85, h * 0.30);
        final outBot = Offset(w * 0.85, h * 0.70);

        final linePaint = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..strokeCap = StrokeCap.round
          ..color = primary.withValues(alpha: isDark ? 0.36 : 0.28);

        canvas.drawLine(inStart, center, linePaint);
        final topBranch = Path()
          ..moveTo(center.dx, center.dy)
          ..quadraticBezierTo(w * 0.65, h * 0.30, outTop.dx, outTop.dy);
        final botBranch = Path()
          ..moveTo(center.dx, center.dy)
          ..quadraticBezierTo(w * 0.65, h * 0.70, outBot.dx, outBot.dy);
        canvas.drawPath(topBranch, linePaint);
        canvas.drawPath(botBranch, linePaint);

        // Animated gliding signal dot: first half enters center, second half exits to category tags
        if (t < 0.5) {
          final u = t * 2.0;
          final pos = Offset.lerp(inStart, center, Curves.easeOut.transform(u))!;
          canvas.drawCircle(pos, 4.2, Paint()..color = gold);
        } else {
          final u = (t - 0.5) * 2.0;
          final pTop = _quadBezier(center, Offset(w * 0.65, h * 0.30), outTop, u);
          final pBot = _quadBezier(center, Offset(w * 0.65, h * 0.70), outBot, u);
          canvas.drawCircle(pTop, 4.0, Paint()..color = GeebyColors.incomeDark);
          canvas.drawCircle(pBot, 4.0, Paint()..color = gold);
        }

        // Two mini frosted destination category pills on the right
        for (final pair in [
          (pos: outTop, color: GeebyColors.incomeDark),
          (pos: outBot, color: gold),
        ]) {
          final pill = RRect.fromRectAndRadius(
            Rect.fromCenter(center: pair.pos, width: 22, height: 15),
            const Radius.circular(8),
          );
          canvas.drawRRect(
            pill,
            Paint()
              ..color = isDark
                  ? const Color(0xFF232946)
                  : Colors.white.withValues(alpha: 0.96),
          );
          canvas.drawRRect(
            pill,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.1
              ..color = pair.color.withValues(alpha: 0.6),
          );
          canvas.drawCircle(pair.pos, 3.2, Paint()..color = pair.color);
        }

        // Incoming source pill on the left
        final inPill = RRect.fromRectAndRadius(
          Rect.fromCenter(center: inStart, width: 16, height: 16),
          const Radius.circular(6),
        );
        canvas.drawRRect(
          inPill,
          Paint()..color = primary.withValues(alpha: 0.22),
        );
        canvas.drawCircle(inStart, 3.2, Paint()..color = primary);

        // Central 3D Crystal-Glass Prism Hub with glowing 4-point gold star
        final hubBob = math.sin(t * math.pi * 2) * 2.2;
        final hubCenter = center + Offset(0, hubBob);
        final hubRect = RRect.fromRectAndRadius(
          Rect.fromCenter(center: hubCenter, width: 42, height: 42),
          const Radius.circular(14),
        );
        canvas.drawRRect(
          hubRect.shift(const Offset(0, 5)),
          Paint()
            ..color = const Color(0xFF9B5DE5).withValues(alpha: 0.28)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9),
        );
        canvas.drawRRect(
          hubRect,
          Paint()
            ..shader = const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF18A979), Color(0xFF111420)],
            ).createShader(hubRect.outerRect),
        );
        canvas.drawRRect(
          hubRect,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2
            ..color = Colors.white.withValues(alpha: 0.55),
        );

        // 4-point golden sparkle star gently pulsing inside hub
        final starR = 10.0 * (0.9 + math.sin(t * math.pi * 4) * 0.12);
        final starPath = Path()
          ..moveTo(hubCenter.dx, hubCenter.dy - starR)
          ..quadraticBezierTo(hubCenter.dx, hubCenter.dy, hubCenter.dx + starR, hubCenter.dy)
          ..quadraticBezierTo(hubCenter.dx, hubCenter.dy, hubCenter.dx, hubCenter.dy + starR)
          ..quadraticBezierTo(hubCenter.dx, hubCenter.dy, hubCenter.dx - starR, hubCenter.dy)
          ..quadraticBezierTo(hubCenter.dx, hubCenter.dy, hubCenter.dx, hubCenter.dy - starR)
          ..close();
        canvas.drawPath(starPath, Paint()..color = const Color(0xFFFFE29A));
        break;
    }
  }

  Offset _quadBezier(Offset p0, Offset p1, Offset p2, double t) {
    final u = 1.0 - t;
    return Offset(
      u * u * p0.dx + 2 * u * t * p1.dx + t * t * p2.dx,
      u * u * p0.dy + 2 * u * t * p1.dy + t * t * p2.dy,
    );
  }

  @override
  bool shouldRepaint(covariant _GeebyScenePainter oldDelegate) =>
      oldDelegate.t != t || oldDelegate.isDark != isDark;
}

/// Subtle Apple Card-style diagonal light shimmer that glides gently across a card.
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
