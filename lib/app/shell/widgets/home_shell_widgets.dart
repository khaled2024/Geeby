part of '../home_shell.dart';

class _ComposeGlassOrb extends StatefulWidget {
  const _ComposeGlassOrb({
    required this.isOpen,
    required this.onTap,
    this.onLongPress,
  });

  final bool isOpen;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  @override
  State<_ComposeGlassOrb> createState() => _ComposeGlassOrbState();
}

class _ComposeGlassOrbState extends State<_ComposeGlassOrb> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap,
      onLongPress: widget.onLongPress,
      child: AnimatedScale(
        scale: _pressed ? 0.90 : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOutCubic,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: widget.isOpen
                ? GeebyColors.terra(isDark)
                : GeebyColors.ink(isDark),
            boxShadow: [
              BoxShadow(
                color: (widget.isOpen
                        ? GeebyColors.terra(isDark)
                        : GeebyColors.emeraldDeep)
                    .withValues(alpha: isDark ? 0.35 : 0.22),
                blurRadius: 14,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: AnimatedRotation(
            turns: widget.isOpen ? 0.125 : 0.0,
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOutBack,
            child: Icon(
              CupertinoIcons.plus,
              color: widget.isOpen
                  ? Colors.white
                  : (isDark ? GeebyColors.darkBg : GeebyColors.lightCard),
              size: 24,
            ),
          ),
        ),
      ),
    );
  }
}

class _DockItem extends StatelessWidget {
  const _DockItem({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final activeColor = GeebyColors.terra(isDark);
    final activeBg = GeebyColors.terraTint(isDark);
    final inactiveColor = GeebyColors.muted(isDark);

    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
          decoration: BoxDecoration(
            color: active ? activeBg : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 19,
                color: active ? activeColor : inactiveColor,
              ),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                  color: active ? activeColor : inactiveColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SmartClipboardBanner extends StatelessWidget {
  const _SmartClipboardBanner({
    required this.suggestion,
    required this.onAccept,
    required this.onDismiss,
  });

  final ParsedTransaction suggestion;
  final VoidCallback onAccept;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final s = GeebyStrings.of(context);
    final dirLabel = switch (suggestion.direction) {
      TransactionDirection.expense => s.isEnglish ? 'Expense' : 'صرف',
      TransactionDirection.income => s.isEnglish ? 'Income' : 'إيداع',
      TransactionDirection.selfTransfer =>
        s.isEnglish ? 'Self Transfer' : 'تحويل داخلي',
    };

    return LiquidGlassCard(
      borderRadius: 24,
      blur: 28,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      borderColor: GeebyColors.mintGlow.withValues(alpha: 0.38),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: GeebyColors.mintGlow.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              CupertinoIcons.doc_on_clipboard_fill,
              size: 19,
              color: isDark ? GeebyColors.mintGlow : GeebyColors.emeraldPrimary,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  s.clipboardDetected(dirLabel),
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${formatMoney(suggestion.amount, currency: suggestion.currency, isEnglish: s.isEnglish)} • ${suggestion.sourceName}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          CupertinoButton(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            minimumSize: const Size(0, 32),
            color: isDark ? GeebyColors.mintGlow : GeebyColors.emeraldPrimary,
            borderRadius: BorderRadius.circular(12),
            onPressed: onAccept,
            child: Text(
              s.add,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: isDark ? GeebyColors.emeraldDeep : Colors.white,
              ),
            ),
          ),
          const SizedBox(width: 4),
          LiquidGlassCircleButton(
            icon: CupertinoIcons.xmark,
            size: 28,
            iconSize: 13,
            onTap: onDismiss,
          ),
        ],
      ),
    );
  }
}


class _RadialFanAction extends StatefulWidget {
  const _RadialFanAction({
    required this.label,
    required this.icon,
    required this.circleColor,
    required this.iconColor,
    required this.isDark,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color circleColor;
  final Color iconColor;
  final bool isDark;
  final VoidCallback onTap;

  @override
  State<_RadialFanAction> createState() => _RadialFanActionState();
}

class _RadialFanActionState extends State<_RadialFanAction> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: () {
        HapticFeedback.selectionClick();
        widget.onTap();
      },
      child: AnimatedScale(
        scale: _pressed ? 0.93 : 1.0,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOutCubic,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: widget.circleColor,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black
                        .withValues(alpha: widget.isDark ? 0.38 : 0.18),
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Icon(
                widget.icon,
                size: 21,
                color: widget.iconColor,
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 8,
              ),
              decoration: BoxDecoration(
                color: GeebyColors.card(widget.isDark),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: GeebyColors.border(widget.isDark),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black
                        .withValues(alpha: widget.isDark ? 0.34 : 0.10),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Text(
                widget.label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: GeebyColors.ink(widget.isDark),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
