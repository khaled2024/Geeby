part of '../transactions_tab.dart';

class _SummaryCol extends StatelessWidget {
  const _SummaryCol({
    required this.label,
    required this.amount,
    required this.blurred,
    required this.dotColor,
  });

  final String label;
  final double amount;
  final bool blurred;
  final Color dotColor;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final s = GeebyStrings.of(context);
    final rawNum = formatMoney(amount, isEnglish: true).replaceFirst('EGP ', '');
    final unit = s.isEnglish ? 'EGP' : 'ج.م';

    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: GeebyColors.muted(isDark),
              ),
            ),
            const SizedBox(height: 5),
            ImageFiltered(
              imageFilter: ImageFilter.blur(
                sigmaX: blurred ? 7 : 0,
                sigmaY: blurred ? 7 : 0,
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: rawNum,
                        style: GeebyTypography.mono(
                          size: 14,
                          weight: FontWeight.w600,
                          color: dotColor,
                        ),
                      ),
                      TextSpan(
                        text: ' $unit',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: dotColor.withValues(alpha: 0.72),
                        ),
                      ),
                    ],
                  ),
                  maxLines: 1,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterChipItem extends StatelessWidget {
  const _FilterChipItem({
    required this.label,
    required this.color,
    required this.selected,
    required this.onTap,
    this.badge,
  });

  final String label;
  final Color color;
  final bool selected;
  final VoidCallback onTap;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final activeBg = GeebyColors.ink(isDark);
    final activeFg = isDark ? GeebyColors.darkBg : GeebyColors.lightCard;

    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 7),
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? activeBg : GeebyColors.card(isDark),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected ? Colors.transparent : GeebyColors.border(isDark),
              width: 1.0,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                  color: selected
                      ? activeFg
                      : Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withValues(alpha: 0.72),
                ),
              ),
              if (badge != null) ...[
                const SizedBox(width: 6),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                  decoration: BoxDecoration(
                    color: selected
                        ? color
                        : color.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    badge!,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      color: selected ? Colors.white : color,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
