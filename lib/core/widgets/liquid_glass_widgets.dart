import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/geeby_theme.dart';

/// Crisp, grounded Apple/Sleek canvas without decorative AI radial orbs (R-01).
class LiquidGlassBackdrop extends StatelessWidget {
  const LiquidGlassBackdrop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ColoredBox(
      color: isDark ? GeebyColors.darkBg : GeebyColors.lightBg,
      child: child,
    );
  }
}

/// Crisp, solid architectural card surface with hairline border (R-10, R-12).
/// Glass blur is reserved strictly for floating overlays (Dock, Header, Sheets).
class LiquidGlassCard extends StatelessWidget {
  const LiquidGlassCard({
    super.key,
    required this.child,
    this.borderRadius = 22,
    this.blur = 0,
    this.padding,
    this.tintColor,
    this.borderColor,
    this.shadowOpacity,
  });

  final Widget child;
  final double borderRadius;
  final double blur;
  final EdgeInsetsGeometry? padding;
  final Color? tintColor;
  final Color? borderColor;
  final double? shadowOpacity;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final radius = BorderRadius.circular(borderRadius);

    return Container(
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: radius,
        color: tintColor ??
            (isDark ? GeebyColors.darkCard : GeebyColors.lightCard),
        border: Border.all(
          color: borderColor ??
              (isDark
                  ? Colors.white.withValues(alpha: 0.075)
                  : const Color(0xFFE6E9F2)),
          width: 0.9,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(
              alpha: shadowOpacity ?? (isDark ? 0.16 : 0.032),
            ),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: child,
    );
  }
}

/// Tactile circular glass button with spring press feedback.
class LiquidGlassCircleButton extends StatefulWidget {
  const LiquidGlassCircleButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.size = 38,
    this.iconSize = 17,
    this.iconColor,
  });

  final IconData icon;
  final VoidCallback onTap;
  final double size;
  final double iconSize;
  final Color? iconColor;

  @override
  State<LiquidGlassCircleButton> createState() =>
      _LiquidGlassCircleButtonState();
}

class _LiquidGlassCircleButtonState extends State<LiquidGlassCircleButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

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
        scale: _pressed ? 0.90 : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOutCubic,
        child: Container(
          width: widget.size,
          height: widget.size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isDark
                ? Colors.white.withValues(alpha: 0.08)
                : Colors.white.withValues(alpha: 0.92),
            border: Border.all(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.12)
                  : GeebyColors.lightBorder,
              width: 0.8,
            ),
          ),
          child: Icon(
            widget.icon,
            size: widget.iconSize,
            color: widget.iconColor ??
                Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.85),
          ),
        ),
      ),
    );
  }
}

/// Opens a floating iOS glass modal sheet with smooth spring animation.
Future<T?> showGeebyGlassSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.48),
    sheetAnimationStyle: AnimationStyle(
      duration: const Duration(milliseconds: 360),
      reverseDuration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    ),
    builder: builder,
  );
}

/// Floating Midnight/Porcelain Glass Sheet with clean header and close pill.
class LiquidGlassSheetContainer extends StatelessWidget {
  const LiquidGlassSheetContainer({
    super.key,
    required this.child,
    this.title,
    this.trailingAction,
  });

  final Widget child;
  final String? title;
  final Widget? trailingAction;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(10, 12, 10, 10 + bottomInset),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(32),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.55 : 0.14),
              blurRadius: 36,
              offset: const Offset(0, 14),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(32),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 34, sigmaY: 34),
            child: Container(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 22),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(32),
                color: isDark
                    ? const Color(0xFF151927).withValues(alpha: 0.94)
                    : Colors.white.withValues(alpha: 0.95),
                border: Border.all(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.14)
                      : Colors.white,
                  width: 0.9,
                ),
              ),
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 38,
                      height: 4.5,
                      decoration: BoxDecoration(
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                    if (title != null) ...[
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              title!,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                          ),
                          if (trailingAction != null) ...[
                            trailingAction!,
                            const SizedBox(width: 8),
                          ],
                          LiquidGlassCircleButton(
                            icon: CupertinoIcons.xmark,
                            size: 32,
                            iconSize: 14,
                            onTap: () => Navigator.pop(context),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                    ] else
                      const SizedBox(height: 14),
                    child,
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Dynamic Island-style top floating toast.
class DynamicGlassToast extends StatelessWidget {
  const DynamicGlassToast({
    super.key,
    required this.message,
    required this.onDismiss,
  });

  final String message;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? GeebyColors.mintGlow : GeebyColors.emeraldPrimary;

    return GestureDetector(
      onTap: onDismiss,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.45 : 0.12),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                color: (isDark ? const Color(0xFF171C2C) : Colors.white)
                    .withValues(alpha: 0.94),
                border: Border.all(
                  color: accent.withValues(alpha: 0.45),
                  width: 0.9,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: accent.withValues(alpha: 0.18),
                    ),
                    child: Icon(
                      CupertinoIcons.checkmark_alt,
                      size: 13,
                      color: accent,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Text(
                      message,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Sleek iOS-style frosted squircle Edit & Delete icon buttons with delete confirmation.
class GeebyEditDeleteActions extends StatelessWidget {
  const GeebyEditDeleteActions({
    super.key,
    required this.onEdit,
    required this.onDelete,
    required this.itemTitle,
  });

  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final String itemTitle;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final editColor =
        isDark ? GeebyColors.mintGlow : GeebyColors.emeraldPrimary;
    final deleteColor =
        isDark ? GeebyColors.expenseDark : GeebyColors.expenseLight;
    final isEn = Localizations.localeOf(context).languageCode == 'en';

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _SquircleIconBtn(
          icon: CupertinoIcons.pencil,
          color: editColor,
          onTap: () {
            HapticFeedback.selectionClick();
            onEdit();
          },
        ),
        const SizedBox(width: 6),
        _SquircleIconBtn(
          icon: CupertinoIcons.trash,
          color: deleteColor,
          onTap: () {
            HapticFeedback.lightImpact();
            showCupertinoDialog<void>(
              context: context,
              builder: (dialogCtx) => CupertinoAlertDialog(
                title: Text(isEn ? 'Delete "$itemTitle"?' : 'حذف "$itemTitle"؟'),
                content: Text(
                  isEn
                      ? 'This item will be permanently removed.'
                      : 'سيتم حذف هذا العنصر نهائياً.',
                ),
                actions: [
                  CupertinoDialogAction(
                    onPressed: () => Navigator.pop(dialogCtx),
                    child: Text(isEn ? 'Cancel' : 'إلغاء'),
                  ),
                  CupertinoDialogAction(
                    isDestructiveAction: true,
                    onPressed: () {
                      Navigator.pop(dialogCtx);
                      onDelete();
                    },
                    child: Text(isEn ? 'Delete' : 'حذف'),
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}

class _SquircleIconBtn extends StatelessWidget {
  const _SquircleIconBtn({
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: color.withValues(alpha: 0.22),
            width: 0.7,
          ),
        ),
        child: Icon(icon, size: 14.5, color: color),
      ),
    );
  }
}
