part of '../dashboard_tab.dart';

class _ActionOrb extends StatefulWidget {
  const _ActionOrb({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  State<_ActionOrb> createState() => _ActionOrbState();
}

class _ActionOrbState extends State<_ActionOrb> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 10),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: () {
          HapticFeedback.lightImpact();
          widget.onTap();
        },
        child: AnimatedScale(
          scale: _pressed ? 0.94 : 1,
          duration: const Duration(milliseconds: 120),
          child: Container(
            width: 82,
            height: 76,
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
            decoration: BoxDecoration(
              color: GeebyColors.card(isDark),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: GeebyColors.border(isDark), width: 1.0),
              boxShadow: [
                BoxShadow(
                  color: GeebyColors.emeraldDeep.withValues(
                    alpha: isDark ? 0.16 : 0.03,
                  ),
                  blurRadius: 4,
                  offset: const Offset(0, 1),
                ),
              ],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(widget.icon, size: 21, color: widget.color),
                const SizedBox(height: 6),
                Text(
                  widget.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: GeebyColors.ink(isDark),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GeebyScrollHeaderDelegate extends SliverPersistentHeaderDelegate {
  const _GeebyScrollHeaderDelegate({
    required this.topInset,
    required this.appName,
    required this.greetingText,
    required this.greetingIcon,
    required this.monthlyExpenses,
    required this.privacyBlurred,
    required this.isDark,
    required this.accent,
    required this.onToggleBlur,
    required this.onToggleTheme,
  });

  final double topInset;
  final String appName;
  final String greetingText;
  final IconData greetingIcon;
  final double monthlyExpenses;
  final bool privacyBlurred;
  final bool isDark;
  final Color accent;
  final VoidCallback onToggleBlur;
  final VoidCallback onToggleTheme;

  @override
  double get maxExtent => 78 + topInset;

  @override
  double get minExtent => 58 + topInset;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final t = (shrinkOffset / (maxExtent - minExtent)).clamp(0.0, 1.0);
    final smoothT = Curves.easeOutCubic.transform(t);
    final titleSize = lerpDouble(24, 18, smoothT)!;
    final blurSigma = lerpDouble(0, 24, smoothT)!;

    final bgColor = GeebyColors.bg(isDark).withValues(alpha: 0.90 * smoothT);
    final borderColor = GeebyColors.border(isDark).withValues(alpha: smoothT);

    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
        child: Container(
          padding: EdgeInsets.fromLTRB(
            16,
            topInset + lerpDouble(10, 6, smoothT)!,
            16,
            lerpDouble(12, 8, smoothT)!,
          ),
          decoration: BoxDecoration(
            color: bgColor,
            border: Border(bottom: BorderSide(color: borderColor, width: 0.8)),
          ),
          child: Row(
            children: [
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: GeebyColors.border(isDark),
                    width: 1.0,
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(11),
                  child: Image.asset(
                    'assets/icon/geeby_icon.png',
                    width: lerpDouble(38, 32, smoothT)!,
                    height: lerpDouble(38, 32, smoothT)!,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Greeting fades out smoothly as header collapses
                    if (smoothT < 0.85)
                      Opacity(
                        opacity: (1.0 - (smoothT / 0.85)).clamp(0.0, 1.0),
                        child: SizedBox(
                          height: lerpDouble(16, 0, smoothT),
                          child: Text(
                            greetingText,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w500,
                                  color: GeebyColors.muted(isDark),
                                ),
                          ),
                        ),
                      ),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          appName,
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(
                                fontSize: titleSize,
                                fontWeight: FontWeight.w800,
                              ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          appName == 'Geeby' ? 'جَيْبي' : 'Geeby',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: accent,
                          ),
                        ),
                        // Compact live monthly spend pill glides in when scrolled!
                        if (smoothT > 0.25) ...[
                          const SizedBox(width: 8),
                          Opacity(
                            opacity: ((smoothT - 0.25) / 0.75).clamp(0.0, 1.0),
                            child: Transform.translate(
                              offset: Offset(0, (1.0 - smoothT) * 8),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: GeebyColors.terraTint(isDark),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: AnimatedAmountText(
                                  amount: monthlyExpenses,
                                  blurred: privacyBlurred,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w800,
                                    color: accent,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              LiquidGlassCircleButton(
                size: lerpDouble(38, 34, smoothT)!,
                iconSize: lerpDouble(17, 15.5, smoothT)!,
                icon: privacyBlurred
                    ? CupertinoIcons.eye_slash_fill
                    : CupertinoIcons.eye_fill,
                onTap: onToggleBlur,
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  onToggleTheme();
                },
                child: Container(
                  width: lerpDouble(38, 34, smoothT)!,
                  height: lerpDouble(38, 34, smoothT)!,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: GeebyColors.terra(isDark),
                  ),
                  child: Icon(
                    isDark
                        ? CupertinoIcons.sun_max_fill
                        : CupertinoIcons.moon_stars_fill,
                    size: lerpDouble(17, 15.5, smoothT)!,
                    color: isDark ? GeebyColors.darkBg : Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _GeebyScrollHeaderDelegate oldDelegate) {
    return oldDelegate.topInset != topInset ||
        oldDelegate.appName != appName ||
        oldDelegate.monthlyExpenses != monthlyExpenses ||
        oldDelegate.privacyBlurred != privacyBlurred ||
        oldDelegate.isDark != isDark ||
        oldDelegate.greetingText != greetingText;
  }
}
