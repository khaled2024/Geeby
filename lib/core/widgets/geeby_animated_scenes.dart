import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:geeby/core/theme/geeby_theme.dart';

part 'animations/geeby_scene_painter.dart';
part 'animations/geeby_motion_effects.dart';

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

