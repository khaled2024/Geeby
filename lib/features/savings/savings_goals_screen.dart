import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/database/geeby_database.dart';
import '../../core/l10n/geeby_strings.dart';
import '../../core/parser/arabic_normalizer.dart';
import '../../core/theme/geeby_theme.dart';
import '../../core/widgets/calm_animated_widgets.dart';
import '../../core/widgets/geeby_animated_scenes.dart';
import '../../core/widgets/ios_selection_widgets.dart';
import '../../core/widgets/liquid_glass_widgets.dart';
import '../transactions/cubit/geeby_cubit.dart';
import '../transactions/cubit/geeby_state.dart';

class SavingsGoalsScreen extends StatelessWidget {
  const SavingsGoalsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? GeebyColors.mintGlow : GeebyColors.emeraldPrimary;
    final s = GeebyStrings.of(context);
    final en = s.isEnglish;

    return LiquidGlassBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: BlocBuilder<GeebyCubit, GeebyState>(
            builder: (context, state) {
              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
                    child: Row(
                      children: [
                        LiquidGlassCircleButton(
                          icon: s.backChevron,
                          onTap: () => Navigator.pop(context),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            en ? 'Goals & Gam3eya' : 'الجمعيات والأهداف',
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                ),
                          ),
                        ),
                        LiquidGlassCircleButton(
                          icon: CupertinoIcons.plus,
                          iconColor: accent,
                          onTap: () => _openAddGoalSheet(context),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 40),
                      physics: const BouncingScrollPhysics(),
                      children: [
                        LiquidGlassCard(
                          borderRadius: 26,
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                en
                                    ? 'Total Saved & Gam3eya'
                                    : 'إجمالي المدخرات والجمعيات',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                              const SizedBox(height: 6),
                              AnimatedAmountText(
                                amount: state.totalSavedInGoals,
                                blurred: state.privacyBlurEnabled,
                                style: Theme.of(context)
                                    .textTheme
                                    .displaySmall!
                                    .copyWith(fontSize: 28),
                              ),
                            ],
                          ),
                        ).animate().fadeIn(duration: 340.ms).slideY(begin: 0.05),
                        const SizedBox(height: 16),
                        if (state.savingsGoals.isEmpty)
                          LiquidGlassCard(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 24,
                              vertical: 36,
                            ),
                            child: Column(
                              children: [
                                const GeebyAnimatedScene(
                                  kind: GeebySceneKind.savingsCoins,
                                  size: 112,
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  en
                                      ? 'Start a savings goal or Gam3eya'
                                      : 'ابدأ هدف توفير أو جمعية',
                                  style:
                                      Theme.of(context).textTheme.titleMedium,
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  en
                                      ? 'Track your savings for a new phone, a trip, or a monthly Gam3eya in real time.'
                                      : 'تابع تحويشتك لموبايل جديد، سفرية، أو جمعية شهرية وشوف التقدم لحظة بلحظة.',
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ).animate().fadeIn(delay: 100.ms)
                        else
                          ...List.generate(state.savingsGoals.length, (i) {
                            final goal = state.savingsGoals[i];
                            final pct = goal.targetAmount > 0
                                ? (goal.savedAmount / goal.targetAmount)
                                    .clamp(0.0, 1.0)
                                : 0.0;
                            final isGam3eya = goal.kind == 'gam3eya';
                            final ringColor =
                                isGam3eya ? GeebyColors.sandGold : accent;

                            return Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: LiquidGlassCard(
                                borderRadius: 24,
                                padding: const EdgeInsets.all(18),
                                child: Column(
                                  children: [
                                    Row(
                                      children: [
                                        SizedBox(
                                          width: 52,
                                          height: 52,
                                          child: Stack(
                                            alignment: Alignment.center,
                                            children: [
                                              TweenAnimationBuilder<double>(
                                                tween:
                                                    Tween(begin: 0, end: pct),
                                                duration: const Duration(
                                                  milliseconds: 700,
                                                ),
                                                curve: Curves.easeOutCubic,
                                                builder: (ctx, val, _) =>
                                                    CircularProgressIndicator(
                                                  value: val,
                                                  strokeWidth: 5,
                                                  backgroundColor: ringColor
                                                      .withValues(alpha: 0.16),
                                                  valueColor:
                                                      AlwaysStoppedAnimation(
                                                    ringColor,
                                                  ),
                                                ),
                                              ),
                                              Text(
                                                '${(pct * 100).toStringAsFixed(0)}%',
                                                style: const TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w800,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 14),
                                        Expanded(
                                          child: GestureDetector(
                                            behavior: HitTestBehavior.opaque,
                                            onTap: () {
                                              HapticFeedback.selectionClick();
                                              _openAddGoalSheet(
                                                context,
                                                existing: goal,
                                              );
                                            },
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  goal.title,
                                                  style: Theme.of(context)
                                                      .textTheme
                                                      .titleMedium,
                                                ),
                                                const SizedBox(height: 4),
                                                Text(
                                                  '${formatMoney(goal.savedAmount, isEnglish: en)} / ${formatMoney(goal.targetAmount, isEnglish: en)}',
                                                  style: Theme.of(context)
                                                      .textTheme
                                                      .bodySmall,
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                        Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.end,
                                          children: [
                                            CupertinoButton(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 12,
                                                vertical: 6,
                                              ),
                                              minimumSize: const Size(0, 30),
                                              color: ringColor.withValues(
                                                  alpha: 0.16),
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                              onPressed: () =>
                                                  _openDepositSheet(
                                                context,
                                                goal,
                                              ),
                                              child: Text(
                                                en ? '+ Deposit' : '+ إيداع',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w700,
                                                  color: ringColor,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(height: 6),
                                            GeebyEditDeleteActions(
                                              itemTitle: goal.title,
                                              onEdit: () => _openAddGoalSheet(
                                                context,
                                                existing: goal,
                                              ),
                                              onDelete: () => context
                                                  .read<GeebyCubit>()
                                                  .deleteSavingsGoal(goal.id),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              )
                                  .animate()
                                  .fadeIn(delay: (50 * i).ms)
                                  .slideY(begin: 0.05),
                            );
                          }),
                      ],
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

  void _openAddGoalSheet(BuildContext context, {SavingsGoal? existing}) {
    final en = GeebyStrings.of(context).isEnglish;
    final isEdit = existing != null;
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final targetCtrl = TextEditingController(
      text: existing != null ? existing.targetAmount.toStringAsFixed(0) : '',
    );
    final initialCtrl = TextEditingController(
      text: existing != null ? existing.savedAmount.toStringAsFixed(0) : '',
    );
    String kind = existing?.kind ?? 'goal';

    showGeebyGlassSheet<void>(
      context: context,
      builder: (sheetCtx) => StatefulBuilder(
        builder: (ctx, setModalState) => LiquidGlassSheetContainer(
          title: isEdit
              ? (en ? 'Edit Savings Goal' : 'تعديل هدف التوفير')
              : (en ? 'New Goal or Gam3eya' : 'هدف توفير أو جمعية جديدة'),
          trailingAction: isEdit
              ? LiquidGlassCircleButton(
                  icon: CupertinoIcons.trash,
                  size: 32,
                  iconSize: 15,
                  iconColor: GeebyColors.expenseDark,
                  onTap: () {
                    context.read<GeebyCubit>().deleteSavingsGoal(existing.id);
                    Navigator.pop(sheetCtx);
                  },
                )
              : null,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              GeebySlidingSegment<String>(
                values: {
                  'goal': en ? 'Savings Goal' : 'هدف توفير',
                  'gam3eya': en ? 'Gam3eya' : 'جمعية شهرية',
                },
                selected: kind,
                onChanged: (v) => setModalState(() => kind = v),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: titleCtrl,
                decoration: InputDecoration(
                  labelText: en
                      ? 'Title (e.g. Dahab Trip / Work Gam3eya)'
                      : 'الاسم (مثلاً: جمعية الشغل / سفرية دهب)',
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: targetCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        labelText:
                            en ? 'Target Amount (EGP)' : 'المبلغ المستهدف (ج.م)',
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: initialCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        labelText: en
                            ? 'Saved So Far'
                            : 'المدخر حالياً (اختياري)',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              GeebyPrimaryButton(
                label: isEdit
                    ? (en ? 'Save Changes' : 'حفظ التعديل')
                    : (en ? 'Create Goal' : 'إنشاء الهدف'),
                onPressed: () {
                  final target = double.tryParse(
                        ArabicNormalizer.normalize(targetCtrl.text)
                            .replaceAll(',', '')
                            .trim(),
                      ) ??
                      0;
                  final initial = double.tryParse(
                        ArabicNormalizer.normalize(initialCtrl.text)
                            .replaceAll(',', '')
                            .trim(),
                      ) ??
                      0;
                  if (titleCtrl.text.trim().isEmpty || target <= 0) return;
                  if (isEdit) {
                    context.read<GeebyCubit>().updateSavingsGoal(
                          id: existing.id,
                          title: titleCtrl.text.trim(),
                          targetAmount: target,
                          savedAmount: initial,
                          kind: kind,
                        );
                  } else {
                    context.read<GeebyCubit>().addSavingsGoal(
                          title: titleCtrl.text.trim(),
                          targetAmount: target,
                          initialSaved: initial,
                          kind: kind,
                        );
                  }
                  Navigator.pop(sheetCtx);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openDepositSheet(BuildContext context, SavingsGoal goal) {
    final ctrl = TextEditingController();
    showGeebyGlassSheet<void>(
      context: context,
      builder: (sheetCtx) => LiquidGlassSheetContainer(
        title: 'إيداع في ${goal.title}',
        trailingAction: LiquidGlassCircleButton(
          icon: CupertinoIcons.trash,
          size: 32,
          iconSize: 15,
          iconColor: GeebyColors.expenseDark,
          onTap: () {
            context.read<GeebyCubit>().deleteSavingsGoal(goal.id);
            Navigator.pop(sheetCtx);
          },
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [250, 500, 1000, 2000].map((v) {
                return GeebyPillChip(
                  label: '+$v ج.م',
                  selected: false,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    ctrl.text = '$v';
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: ctrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'مبلغ الإيداع (ج.م)'),
            ),
            const SizedBox(height: 18),
            GeebyPrimaryButton(
              label: 'تأكيد الإيداع',
              onPressed: () {
                final dep = double.tryParse(
                      ArabicNormalizer.normalize(ctrl.text)
                          .replaceAll(',', '')
                          .trim(),
                    ) ??
                    0;
                if (dep <= 0) return;
                GeebyCelebrationOverlay.show(context);
                context.read<GeebyCubit>().addDepositToGoal(goal, dep);
                Navigator.pop(sheetCtx);
              },
            ),
          ],
        ),
      ),
    );
  }
}
