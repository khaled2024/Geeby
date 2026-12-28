import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:share_plus/share_plus.dart';

import 'package:geeby/core/constants/categories_catalog.dart';
import 'package:geeby/core/l10n/geeby_strings.dart';
import 'package:geeby/core/theme/geeby_theme.dart';
import 'package:geeby/core/widgets/calm_animated_widgets.dart';
import 'package:geeby/core/widgets/ios_selection_widgets.dart';
import 'package:geeby/core/widgets/liquid_glass_widgets.dart';
import 'package:geeby/app/cubit/geeby_cubit.dart';
import 'package:geeby/app/cubit/geeby_state.dart';

/// Polished editorial Monthly Summary Report Sheet (Apple / Revolut style).
class MonthlyWrappedSheet extends StatelessWidget {
  const MonthlyWrappedSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = GeebyColors.terra(isDark);
    final s = GeebyStrings.of(context);
    final en = s.isEnglish;

    return BlocBuilder<GeebyCubit, GeebyState>(
      builder: (context, state) {
        final byCategory = state.expenseByCategory.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value));
        final topCat = byCategory.isNotEmpty
            ? CategoriesCatalog.byId(byCategory.first.key)
            : null;
        final topCatAmount =
            byCategory.isNotEmpty ? byCategory.first.value : 0.0;
        final topMerchant = state.topMerchant;
        final mom = state.monthOverMonthChangePct;

        final daysElapsed =
            (DateTime.now().difference(state.currentCycleStart).inDays + 1)
                .clamp(1, 31);
        final dailyAvg = state.monthlyExpenses / daysElapsed;
        final savedBudgetPct =
            ((1.0 - state.budgetProgress) * 100).clamp(0.0, 100.0);

        final statusText = state.budgetProgress < 0.70
            ? (en ? 'Great • Within budget' : 'أداء ممتاز • ضمن الميزانية')
            : state.budgetProgress < 0.95
                ? (en
                    ? 'Heads up • Near budget limit'
                    : 'انتبه • اقتربت من سقف الميزانية')
                : (en ? 'Over monthly budget' : 'تجاوزت الميزانية المحددة');
        final statusColor = state.budgetProgress < 0.70
            ? GeebyColors.sage(isDark)
            : state.budgetProgress < 0.95
                ? GeebyColors.amber(isDark)
                : GeebyColors.terra(isDark);
        final statusBg = state.budgetProgress < 0.70
            ? GeebyColors.sageTint(isDark)
            : state.budgetProgress < 0.95
                ? GeebyColors.amberTint(isDark)
                : GeebyColors.terraTint(isDark);

        return LiquidGlassSheetContainer(
          title: s.monthlyWrapped,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // ── Cairo Paper Monthly Recap Card ──
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  color: GeebyColors.bg(isDark),
                  border: Border.all(
                    color: GeebyColors.border(isDark),
                    width: 1.0,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: statusBg,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 6,
                                height: 6,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: statusColor,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                statusText,
                                style: TextStyle(
                                  color: statusColor,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (mom != null)
                          Text(
                            mom <= 0
                                ? (en
                                    ? 'Saved ${mom.abs().toStringAsFixed(0)}%'
                                    : 'وفّرت ${mom.abs().toStringAsFixed(0)}%')
                                : '+${mom.toStringAsFixed(0)}%',
                            style: TextStyle(
                              color: statusColor,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(
                      en ? 'Total Actual Spending' : 'إجمالي المصروفات الفعلية',
                      style: TextStyle(
                        color: GeebyColors.muted(isDark),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    AnimatedAmountText(
                      amount: state.monthlyExpenses,
                      blurred: state.privacyBlurEnabled,
                      style: GeebyTypography.serif(
                        size: 32,
                        weight: FontWeight.w700,
                        color: GeebyColors.ink(isDark),
                      ),
                    ),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: LinearProgressIndicator(
                        value: state.budgetProgress,
                        minHeight: 6,
                        backgroundColor: GeebyColors.border(isDark),
                        valueColor: AlwaysStoppedAnimation(statusColor),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${s.remaining} ${formatMoney(state.freeToSpendRemaining, isEnglish: en)}',
                          style: GeebyTypography.mono(
                            size: 11.5,
                            weight: FontWeight.w600,
                            color: GeebyColors.muted(isDark),
                          ),
                        ),
                        Text(
                          en
                              ? '${savedBudgetPct.toStringAsFixed(0)}% budget left'
                              : 'متبقي ${savedBudgetPct.toStringAsFixed(0)}% من الميزانية',
                          style: TextStyle(
                            color: statusColor,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ).animate().fadeIn(duration: 320.ms).slideY(begin: 0.04),

              const SizedBox(height: 14),

              // ── 2x2 Bento Highlights Grid ──
              Row(
                children: [
                  Expanded(
                    child: _ReportTile(
                      icon: topCat?.icon ?? CupertinoIcons.tag_fill,
                      color: topCat?.color ?? GeebyColors.sandGold,
                      label: s.topCategory,
                      value: topCat?.label(en) ?? '—',
                      sub: topCat != null
                          ? formatMoney(topCatAmount, isEnglish: en)
                          : (en ? 'None' : 'لا يوجد'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _ReportTile(
                      icon: CupertinoIcons.flame_fill,
                      color: accent,
                      label: en ? 'Daily Average' : 'المتوسط اليومي',
                      value: formatMoney(dailyAvg, isEnglish: en),
                      sub: en ? 'Over $daysElapsed days' : 'خلال $daysElapsed يوم',
                    ),
                  ),
                ],
              ).animate().fadeIn(delay: 70.ms).slideY(begin: 0.04),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _ReportTile(
                      icon: CupertinoIcons.arrow_right_arrow_left,
                      color: GeebyColors.selfTransferLight,
                      label: s.selfTransfers,
                      value: formatMoney(
                        state.monthlySelfTransfers,
                        isEnglish: en,
                      ),
                      sub: en ? 'Excluded from spend' : 'مفصولة عن الصرف',
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _ReportTile(
                      icon: CupertinoIcons.bag_fill,
                      color: GeebyColors.incomeLight,
                      label: topMerchant != null
                          ? s.topMerchant
                          : (en ? 'Transactions' : 'عدد العمليات'),
                      value: topMerchant != null
                          ? topMerchant.key
                          : s.txCountLabel(state.cycleTransactions.length),
                      sub: topMerchant != null
                          ? formatMoney(topMerchant.value, isEnglish: en)
                          : s.currentCycle,
                    ),
                  ),
                ],
              ).animate().fadeIn(delay: 130.ms).slideY(begin: 0.04),

              const SizedBox(height: 18),

              // ── Share Summary Button ──
              GeebyPrimaryButton(
                label: en ? 'Share Monthly Summary' : 'مشاركة ملخص الشهر',
                icon: CupertinoIcons.share,
                onPressed: () {
                  Share.share(
                    'ملخص شهري على جيبي ✨\n'
                    '• إجمالي المصروفات: ${formatMoney(state.monthlyExpenses)}\n'
                    '• أعلى فئة: ${topCat?.nameAr ?? "-"}\n'
                    '• نسبة الاستهلاك من الميزانية: ${(state.budgetProgress * 100).toStringAsFixed(0)}%\n'
                    '• عدد المعاملات: ${state.cycleTransactions.length}',
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ReportTile extends StatelessWidget {
  const _ReportTile({
    required this.icon,
    required this.color,
    required this.label,
    required this.value,
    required this.sub,
  });

  final IconData icon;
  final Color color;
  final String label;
  final String value;
  final String sub;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.06)
            : Colors.black.withValues(alpha: 0.035),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.08)
              : Colors.black.withValues(alpha: 0.05),
          width: 0.7,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, size: 14, color: color),
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            sub,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontSize: 11,
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.55),
                ),
          ),
        ],
      ),
    );
  }
}
