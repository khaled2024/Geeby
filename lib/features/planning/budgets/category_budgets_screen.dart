import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:geeby/core/constants/categories_catalog.dart';
import 'package:geeby/core/l10n/geeby_strings.dart';
import 'package:geeby/core/services/parser/arabic_normalizer.dart';
import 'package:geeby/core/theme/geeby_theme.dart';
import 'package:geeby/core/widgets/calm_animated_widgets.dart';
import 'package:geeby/core/widgets/ios_selection_widgets.dart';
import 'package:geeby/core/widgets/liquid_glass_widgets.dart';
import 'package:geeby/app/cubit/geeby_cubit.dart';
import 'package:geeby/app/cubit/geeby_state.dart';

class CategoryBudgetsScreen extends StatelessWidget {
  const CategoryBudgetsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final s = GeebyStrings.of(context);

    return LiquidGlassBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: BlocBuilder<GeebyCubit, GeebyState>(
            builder: (context, state) {
              final budgetMap = {
                for (final b in state.budgets) b.categoryId: b.monthlyLimit,
              };
              final spendMap = state.expenseByCategory;
              final categories = CategoriesCatalog.expenseCategories;

              return Column(
                children: [
                  // Header (1:1 Cairo Paper Category Caps)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
                    child: Row(
                      children: [
                        LiquidGlassCircleButton(
                          icon: s.backChevron,
                          onTap: () => Navigator.pop(context),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            s.isEnglish ? 'Category Caps' : 'ميزانيات الفئات',
                            style: GeebyTypography.serif(
                              size: 24,
                              weight: FontWeight.w700,
                              color: GeebyColors.ink(isDark),
                            ),
                          ),
                        ),
                        Text(
                          formatMoney(
                            state.monthlyBudget,
                            isEnglish: s.isEnglish,
                          ),
                          style: GeebyTypography.mono(
                            size: 13.5,
                            weight: FontWeight.w600,
                            color: GeebyColors.terra(isDark),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 40),
                      physics: const BouncingScrollPhysics(),
                      itemCount: categories.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, i) {
                        final cat = categories[i];
                        final limit = budgetMap[cat.id];
                        final spent = spendMap[cat.id] ?? 0.0;
                        final ratio = (limit != null && limit > 0)
                            ? (spent / limit).clamp(0.0, 1.0)
                            : 0.0;
                        final isOver = limit != null && spent >= limit;
                        final isNear =
                            limit != null && !isOver && ratio >= 0.80;
                        final remaining =
                            limit != null ? (limit - spent).clamp(0.0, limit) : 0.0;

                        final palette = GeebyColors.chartPalette(isDark);
                        final barColor = (isOver || isNear)
                            ? GeebyColors.terra(isDark)
                            : palette[i % palette.length];

                        return GestureDetector(
                          onTap: () => _openLimitSheet(context, cat, limit),
                          child: LiquidGlassCard(
                            borderRadius: 18,
                            padding: const EdgeInsets.fromLTRB(16, 15, 16, 14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        cat.label(s.isEnglish),
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w700,
                                          color: GeebyColors.ink(isDark),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    if (limit != null)
                                      Text(
                                        '${formatMoney(spent, isEnglish: true).replaceFirst('EGP ', '')} / ${formatMoney(limit, isEnglish: s.isEnglish)}',
                                        style: GeebyTypography.mono(
                                          size: 12.5,
                                          weight: FontWeight.w600,
                                          color: barColor,
                                        ),
                                      )
                                    else
                                      Text(
                                        s.isEnglish ? 'Set cap' : 'تحديد سقف',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: GeebyColors.muted(isDark),
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Container(
                                  height: 6,
                                  decoration: BoxDecoration(
                                    color: GeebyColors.elevated(isDark),
                                    borderRadius: BorderRadius.circular(99),
                                    border: Border.all(
                                      color: GeebyColors.border(isDark)
                                          .withValues(alpha: 0.6),
                                      width: 0.6,
                                    ),
                                  ),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(99),
                                    child: TweenAnimationBuilder<double>(
                                      tween: Tween(begin: 0, end: ratio),
                                      duration:
                                          const Duration(milliseconds: 540),
                                      curve: Curves.easeOutCubic,
                                      builder: (ctx, val, _) =>
                                          LinearProgressIndicator(
                                        value: val,
                                        minHeight: 6,
                                        backgroundColor: Colors.transparent,
                                        valueColor:
                                            AlwaysStoppedAnimation(barColor),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 9),
                                Text(
                                  limit == null
                                      ? (s.isEnglish
                                          ? 'Tap to set a monthly spending cap'
                                          : 'اضغط لتحديد سقف شهري لهذه الفئة')
                                      : isOver
                                          ? (s.isEnglish
                                              ? 'Over cap • ${formatMoney(spent - limit, isEnglish: true)} exceeded'
                                              : 'تجاوزت الحد بـ ${formatMoney(spent - limit)}')
                                          : isNear
                                              ? (s.isEnglish
                                                  ? 'Near cap • ${formatMoney(remaining, isEnglish: true)} left'
                                                  : 'قربت من الحد • متبقي ${formatMoney(remaining)}')
                                              : (s.isEnglish
                                                  ? '${formatMoney(remaining, isEnglish: true)} remaining'
                                                  : 'متبقي ${formatMoney(remaining)}'),
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: (isOver || isNear)
                                        ? FontWeight.w600
                                        : FontWeight.w500,
                                    color: (isOver || isNear)
                                        ? GeebyColors.terra(isDark)
                                        : GeebyColors.muted(isDark),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                            .animate()
                            .fadeIn(delay: (45 * i).ms)
                            .slideY(begin: 0.05);
                      },
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  void _openLimitSheet(
    BuildContext context,
    GeebyCategory cat,
    double? currentLimit,
  ) {
    final en = GeebyStrings.of(context).isEnglish;
    final ctrl = TextEditingController(
      text: currentLimit != null ? currentLimit.toStringAsFixed(0) : '',
    );
    showGeebyGlassSheet<void>(
      context: context,
      builder: (sheetCtx) => LiquidGlassSheetContainer(
        title: en ? '${cat.nameEn} Cap' : 'سقف ${cat.nameAr}',
        trailingAction: currentLimit != null
            ? LiquidGlassCircleButton(
                icon: CupertinoIcons.trash,
                size: 32,
                iconSize: 15,
                iconColor: GeebyColors.expenseDark,
                onTap: () {
                  context.read<GeebyCubit>().removeCategoryBudget(cat.id);
                  Navigator.pop(sheetCtx);
                },
              )
            : null,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: ctrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: en
                    ? 'Monthly Category Cap (EGP)'
                    : 'الحد الشهري للفئة (ج.م)',
                hintText: en ? 'e.g. 2500' : 'مثلاً: 2500',
              ),
            ),
            const SizedBox(height: 18),
            GeebyPrimaryButton(
              label: en ? 'Save Cap' : 'حفظ السقف',
              onPressed: () {
                final val = double.tryParse(
                      ArabicNormalizer.normalize(ctrl.text)
                          .replaceAll(',', '')
                          .trim(),
                    ) ??
                    0;
                if (val <= 0) return;
                context.read<GeebyCubit>().setCategoryBudget(cat.id, val);
                Navigator.pop(sheetCtx);
              },
            ),
          ],
        ),
      ),
    );
  }
}
