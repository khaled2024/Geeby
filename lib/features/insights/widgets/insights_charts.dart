part of '../insights_tab.dart';

class _RingSegment {
  const _RingSegment({
    required this.fraction,
    required this.color,
    required this.highlighted,
  });

  final double fraction;
  final Color color;
  final bool highlighted;
}

/// Custom Apple Health / Revolut-style slim rounded-cap segmented radial ring.
class _RoundedSegmentRingPainter extends CustomPainter {
  _RoundedSegmentRingPainter({
    required this.segments,
    required this.progress,
    required this.trackColor,
  });

  final List<_RingSegment> segments;
  final double progress;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width / 2) - 14;
    final rect = Rect.fromCircle(center: center, radius: radius);

    // Subtle background ring track
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = trackColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 15,
    );

    if (segments.isEmpty) return;

    final gapAngle = segments.length > 1 ? 0.13 : 0.0;
    final totalAvailable = (math.pi * 2) - (gapAngle * segments.length);
    var startAngle = -math.pi / 2;

    for (final seg in segments) {
      final sweep = (totalAvailable * seg.fraction * progress).clamp(0.0, math.pi * 2);
      if (sweep > 0.01) {
        final strokeW = seg.highlighted ? 19.0 : 15.0;

        // Soft glowing halo behind highlighted segment
        if (seg.highlighted) {
          canvas.drawArc(
            rect,
            startAngle,
            sweep,
            false,
            Paint()
              ..color = seg.color.withValues(alpha: 0.35)
              ..style = PaintingStyle.stroke
              ..strokeWidth = strokeW + 6
              ..strokeCap = StrokeCap.round
              ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
          );
        }

        canvas.drawArc(
          rect,
          startAngle,
          sweep,
          false,
          Paint()
            ..color = seg.color
            ..style = PaintingStyle.stroke
            ..strokeWidth = strokeW
            ..strokeCap = StrokeCap.round,
        );
      }
      startAngle += (totalAvailable * seg.fraction) + gapAngle;
    }
  }

  @override
  bool shouldRepaint(covariant _RoundedSegmentRingPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.segments != segments;
}

class _MiniKpiCard extends StatelessWidget {
  const _MiniKpiCard({
    required this.icon,
    required this.color,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final Color color;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return LiquidGlassCard(
      borderRadius: 20,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, size: 17, color: color),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: 11.5,
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withValues(alpha: 0.55),
                      ),
                ),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
