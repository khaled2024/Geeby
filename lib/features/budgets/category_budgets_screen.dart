import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/database/categories_catalog.dart';
import '../../core/l10n/geeby_strings.dart';
import '../../core/parser/arabic_normalizer.dart';
import '../../core/theme/geeby_theme.dart';
import '../../core/widgets/calm_animated_widgets.dart';
import '../../core/widgets/ios_selection_widgets.dart';
import '../../core/widgets/liquid_glass_widgets.dart';
import '../transactions/cubit/geeby_cubit.dart';
import '../transactions/cubit/geeby_state.dart';

class CategoryBudgetsScreen extends StatelessWidget {
  const CategoryBudgetsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? GeebyColors.mintGlow : GeebyColors.emeraldPrimary;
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
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                    child: Row(
                      children: [
                        LiquidGlassCircleButton(
                          icon: s.backChevron,
                          onTap: () => Navigator.pop(context),
                        ),
                        Expanded(
                          child: Column(
                            children: [
                              Text(
                                s.isEnglish
                                    ? 'Category Budgets'
                                    : 'ميزانيات الفئات',
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w800,
                                    ),
                              ),
                              Text(
                                s.isEnglish
                                    ? 'ميزانيات الفئات'
                                    : 'Category Budgets',
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(
                                      fontSize: 11,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface
                                          .withValues(alpha: 0.50),
                                    ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 40),
                      ],
                    ),
                  ),
                  Expanded(
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 6, 20, 40),
                      physics: const BouncingScrollPhysics(),
                      itemCount: categories.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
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

                        final barColor = isOver
                            ? GeebyColors.expenseDark
                            : isNear
                                ? GeebyColors.reviewDark
                                : accent;

                        return GestureDetector(
                          onTap: () => _openLimitSheet(context, cat, limit),
                          child: LiquidGlassCard(
                            borderRadius: 22,
                            padding: const EdgeInsets.all(16),
                            borderColor: isOver
                                ? GeebyColors.expenseDark
                                    .withValues(alpha: 0.55)
                                : isNear
                                    ? GeebyColors.reviewDark
                                        .withValues(alpha: 0.5)
                                    : null,
                            child: Column(
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      width: 40,
                                      height: 40,
                                      decoration: BoxDecoration(
                                        color:
                                            cat.color.withValues(alpha: 0.16),
                                        borderRadius: BorderRadius.circular(13),
                                      ),
                                      child: Icon(
                                        cat.icon,
                                        color: cat.color,
                                        size: 20,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            cat.label(s.isEnglish),
                                            style: Theme.of(context)
                                                .textTheme
                                                .titleMedium,
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            limit == null
                                                ? (s.isEnglish
                                                    ? 'Tap to set monthly cap'
                                                    : 'اضغط لتحديد سقف شهري')
                                                : (s.isEnglish
                                                    ? 'Spent ${formatMoney(spent, isEnglish: true)} of ${formatMoney(limit, isEnglish: true)}'
                                                    : 'صرفت ${formatMoney(spent)} من ${formatMoney(limit)}'),
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodySmall,
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (isOver || isNear)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 5,
                                        ),
                                        decoration: BoxDecoration(
                                          color: isOver
                                              ? (isDark
                                                  ? GeebyColors.expenseDark
                                                      .withValues(alpha: 0.18)
                                                  : GeebyColors.expenseTint)
                                              : (isDark
                                                  ? GeebyColors.sandGold
                                                      .withValues(alpha: 0.18)
                                                  : GeebyColors.goldTint),
                                          borderRadius:
                                              BorderRadius.circular(99),
                                        ),
                                        child: Text(
                                          isOver
                                              ? (s.isEnglish
                                                  ? 'Over limit'
                                                  : 'تجاوزت الحد')
                                              : (s.isEnglish
                                                  ? 'Near 80%'
                                                  : 'قربت 80%'),
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                            color: isOver
                                                ? (isDark
                                                    ? GeebyColors.expenseDark
                                                    : GeebyColors.expenseLight)
                                                : (isDark
                                                    ? GeebyColors.sandGold
                                                    : GeebyColors.onGoldTint),
                                          ),
                                        ),
                                      )
                                    else if (limit != null)
                                      Text(
                                        '${(ratio * 100).round()}%',
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w800,
                                          color: accent,
                                        ),
                                      )
                                    else
                                      Icon(
                                        CupertinoIcons.slider_horizontal_3,
                                        size: 18,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurface
                                            .withValues(alpha: 0.45),
                                      ),
                                  ],
                                ),
                                if (limit != null) ...[
                                  const SizedBox(height: 12),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(99),
                                    child: TweenAnimationBuilder<double>(
                                      tween: Tween(begin: 0, end: ratio),
                                      duration:
                                          const Duration(milliseconds: 650),
                                      curve: Curves.easeOutCubic,
                                      builder: (ctx, val, _) =>
                                          LinearProgressIndicator(
                                        value: val,
                                        minHeight: 7,
                                        backgroundColor:
                                            barColor.withValues(alpha: 0.14),
                                        valueColor:
                                            AlwaysStoppedAnimation(barColor),
                                      ),
                                    ),
                                  ),
                                ],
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
    final ctrl = TextEditingController(
      text: currentLimit != null ? currentLimit.toStringAsFixed(0) : '',
    );
    showGeebyGlassSheet<void>(
      context: context,
      builder: (sheetCtx) => LiquidGlassSheetContainer(
        title: 'سقف ${cat.nameAr}',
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
              decoration: const InputDecoration(
                labelText: 'الحد الشهري للفئة (ج.م)',
                hintText: 'مثلاً: 2500',
              ),
            ),
            const SizedBox(height: 18),
            GeebyPrimaryButton(
              label: 'حفظ السقف',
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
