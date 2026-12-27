import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../database/categories_catalog.dart';
import '../database/geeby_database.dart';
import '../l10n/geeby_strings.dart';
import '../parser/parsed_transaction.dart';
import '../theme/geeby_theme.dart';
import 'liquid_glass_widgets.dart';

final _egpFormatter = NumberFormat('#,##0.##', 'en_US');

String formatMoney(
  double amount, {
  String currency = 'EGP',
  bool isEnglish = false,
}) {
  final formatted = _egpFormatter.format(amount);
  if (currency == 'EGP') {
    return isEnglish ? 'EGP $formatted' : '$formatted ج.م';
  }
  return '$formatted $currency';
}

/// Smoothly counts up/down when the numeric value changes and supports calm Privacy Blur.
class AnimatedAmountText extends StatelessWidget {
  const AnimatedAmountText({
    super.key,
    required this.amount,
    required this.style,
    this.currency = 'EGP',
    this.blurred = false,
    this.prefix = '',
  });

  final double amount;
  final TextStyle style;
  final String currency;
  final bool blurred;
  final String prefix;

  @override
  Widget build(BuildContext context) {
    final isEn = GeebyStrings.of(context).isEnglish;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: amount),
      duration: const Duration(milliseconds: 650),
      curve: Curves.easeOutCubic,
      builder: (context, value, _) {
        final textWidget = Text(
          '$prefix${formatMoney(value, currency: currency, isEnglish: isEn)}',
          style: style.copyWith(
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        );
        return ImageFiltered(
          imageFilter: ImageFilter.blur(
            sigmaX: blurred ? 9 : 0,
            sigmaY: blurred ? 9 : 0,
          ),
          child: textWidget,
        );
      },
    );
  }
}

/// Signature iOS Liquid Glass emerald sanctuary hero card for Geeby.
class BreathingEmeraldHeroCard extends StatefulWidget {
  const BreathingEmeraldHeroCard({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  State<BreathingEmeraldHeroCard> createState() =>
      _BreathingEmeraldHeroCardState();
}

class _BreathingEmeraldHeroCardState extends State<BreathingEmeraldHeroCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 7),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final wave = math.sin(_controller.value * math.pi);
        return Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(32),
            boxShadow: [
              BoxShadow(
                color: GeebyColors.emeraldPrimary.withValues(alpha: 0.30),
                blurRadius: 30,
                offset: const Offset(0, 14),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(32),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(32),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      const Color(0xFF0E463F).withValues(alpha: 0.82),
                      Color.lerp(
                        const Color(0xFF0C3B35),
                        const Color(0xFF145950),
                        wave,
                      )!
                          .withValues(alpha: 0.78),
                      const Color(0xFF071F1D).withValues(alpha: 0.88),
                    ],
                  ),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.22 + 0.06 * wave),
                    width: 0.9,
                  ),
                ),
                child: Stack(
                  children: [
                    // Specular top-left glass reflection sheen
                    Positioned(
                      top: -50 + (wave * 10),
                      left: -30,
                      child: Container(
                        width: 190,
                        height: 150,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              GeebyColors.mintGlow.withValues(alpha: 0.22),
                              Colors.transparent,
                            ],
                          ),
                        ),
                      ),
                    ),
                    // Warm sand-gold ambient refraction orb
                    Positioned(
                      bottom: -48,
                      right: -20 + (wave * 10),
                      child: Container(
                        width: 170,
                        height: 170,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              GeebyColors.sandGold.withValues(alpha: 0.16),
                              Colors.transparent,
                            ],
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(24),
                      child: child,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
      child: widget.child,
    );
  }
}

class TransactionTileCard extends StatelessWidget {
  const TransactionTileCard({
    super.key,
    required this.tx,
    required this.blurred,
    this.onTap,
  });

  final Transaction tx;
  final bool blurred;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final s = GeebyStrings.of(context);
    final category = CategoriesCatalog.byId(tx.categoryId);
    final dir = TransactionDirection.values[tx.direction.clamp(0, 2)];
    final isReview = tx.status == 'needs_review';

    final amountColor = switch (dir) {
      TransactionDirection.expense =>
        isDark ? GeebyColors.expenseDark : GeebyColors.expenseLight,
      TransactionDirection.income =>
        isDark ? GeebyColors.incomeDark : GeebyColors.incomeLight,
      TransactionDirection.selfTransfer =>
        isDark ? GeebyColors.selfTransferDark : GeebyColors.selfTransferLight,
    };

    final prefix = switch (dir) {
      TransactionDirection.expense => '-',
      TransactionDirection.income => '+',
      TransactionDirection.selfTransfer => '⇄ ',
    };

    final hasVisibleSecondary = tx.secondarySourceName != null &&
        !tx.secondarySourceName!.startsWith('recurring_') &&
        !tx.secondarySourceName!.startsWith('debt_');
    final primarySource = s.localizeSource(tx.sourceName);
    final sourceLabel = hasVisibleSecondary
        ? '$primarySource + ${s.localizeSource(tx.secondarySourceName!)}'
        : primarySource;

    final titleText = (tx.merchantOrRecipient?.isNotEmpty == true)
        ? tx.merchantOrRecipient!
        : category.label(s.isEnglish);

    final timeLabel =
        DateFormat('d MMM • h:mm a', s.localeTag).format(tx.timestamp);

    final tileIconBg = switch (dir) {
      TransactionDirection.income =>
        isDark ? const Color(0xFF003824) : GeebyColors.incomeTint,
      TransactionDirection.selfTransfer =>
        isDark ? const Color(0xFF1A2644) : GeebyColors.selfTransferTint,
      TransactionDirection.expense =>
        isDark ? const Color(0xFF222638) : GeebyColors.lightBg,
    };
    final tileIconColor = switch (dir) {
      TransactionDirection.income =>
        isDark ? GeebyColors.incomeDark : GeebyColors.incomeLight,
      TransactionDirection.selfTransfer =>
        isDark ? GeebyColors.selfTransferDark : GeebyColors.selfTransferLight,
      TransactionDirection.expense =>
        isDark ? Colors.white : GeebyColors.emeraldDeep,
    };

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        color: Colors.transparent,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: isReview
                    ? GeebyColors.goldTint
                    : tileIconBg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                isReview ? Icons.help_outline_rounded : category.icon,
                color: isReview ? GeebyColors.onGoldTint : tileIconColor,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    titleText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: isDark
                              ? const Color(0xFF222638)
                              : GeebyColors.lightBg,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          sourceLabel,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: Theme.of(context)
                                .colorScheme
                                .onSurface
                                .withValues(alpha: 0.65),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          timeLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(
                                fontSize: 11.5,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurface
                                    .withValues(alpha: 0.50),
                              ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                ImageFiltered(
                  imageFilter: ImageFilter.blur(
                    sigmaX: blurred ? 7 : 0,
                    sigmaY: blurred ? 7 : 0,
                  ),
                  child: Text(
                    isReview && tx.amount <= 0
                        ? s.needsAmount
                        : '$prefix${formatMoney(tx.amount, currency: tx.currency, isEnglish: s.isEnglish)}',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: isReview
                          ? (isDark
                              ? GeebyColors.reviewDark
                              : GeebyColors.reviewLight)
                          : amountColor,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                if (dir == TransactionDirection.selfTransfer)
                  Text(
                    s.excludedFromSpend,
                    style: TextStyle(
                      fontSize: 10,
                      color: amountColor.withValues(alpha: 0.85),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// iOS inset-grouped Liquid Glass list: one frosted rounded card, hairline separators.
class TransactionGroup extends StatelessWidget {
  const TransactionGroup({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return LiquidGlassCard(
      borderRadius: 22,
      blur: 22,
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            children[i],
            if (i < children.length - 1)
              Divider(
                height: 0.5,
                thickness: 0.5,
                indent: 72,
                color: isDark
                    ? Colors.white.withValues(alpha: 0.10)
                    : Colors.black.withValues(alpha: 0.08),
              ),
          ],
        ],
      ),
    );
  }
}
