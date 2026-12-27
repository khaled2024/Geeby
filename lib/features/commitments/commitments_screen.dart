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

class CommitmentsScreen extends StatelessWidget {
  const CommitmentsScreen({super.key});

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
                  // Top iOS Navigation Bar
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
                            en ? 'Bills & Subscriptions' : 'الأقساط والاشتراكات',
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
                          onTap: () => _openAddSheet(context),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 40),
                      physics: const BouncingScrollPhysics(),
                      children: [
                        // Bento Hero Summary
                        LiquidGlassCard(
                          borderRadius: 26,
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                en
                                    ? 'Remaining commitments this month'
                                    : 'الالتزامات المتبقية هذا الشهر',
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface
                                          .withValues(alpha: 0.6),
                                    ),
                              ),
                              const SizedBox(height: 6),
                              AnimatedAmountText(
                                amount: state.unpaidCommitmentsTotal,
                                blurred: state.privacyBlurEnabled,
                                style: Theme.of(context)
                                    .textTheme
                                    .displaySmall!
                                    .copyWith(fontSize: 28),
                              ),
                              const SizedBox(height: 14),
                              Row(
                                children: [
                                  Expanded(
                                    child: _MiniPill(
                                      label: en
                                          ? 'Total Commitments'
                                          : 'إجمالي الالتزامات',
                                      value: formatMoney(
                                        state.totalMonthlyCommitments,
                                        isEnglish: en,
                                      ),
                                      color: accent,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: _MiniPill(
                                      label: s.freeToSpend,
                                      value: formatMoney(
                                        state.freeToSpendRemaining,
                                        isEnglish: en,
                                      ),
                                      color: GeebyColors.incomeDark,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ).animate().fadeIn(duration: 360.ms).slideY(begin: 0.05),
                        const SizedBox(height: 18),

                        if (state.recurringItems.isEmpty)
                          LiquidGlassCard(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 24,
                              vertical: 36,
                            ),
                            child: Column(
                              children: [
                                const GeebyAnimatedScene(
                                  kind: GeebySceneKind.calendarBell,
                                  size: 112,
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  en
                                      ? 'Add your fixed bills & installments'
                                      : 'أضف أقساطك واشتراكاتك الثابتة',
                                  style:
                                      Theme.of(context).textTheme.titleMedium,
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  en
                                      ? 'Like ValU, credit card, internet, Netflix, or rent — so we calculate your true free-to-spend money.'
                                      : 'زي ValU، كريدت كارد، فاتورة النت، Netflix أو الإيجار — عشان نحسبلك الفلوس الحرة في جيبك.',
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ).animate().fadeIn(delay: 120.ms)
                        else
                          ...List.generate(state.recurringItems.length, (i) {
                            final item = state.recurringItems[i];
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: LiquidGlassCard(
                                borderRadius: 22,
                                padding: const EdgeInsets.all(16),
                                child: Row(
                                  children: [
                                    GestureDetector(
                                      onTap: () {
                                        HapticFeedback.lightImpact();
                                        if (!item.paidThisCycle) {
                                          GeebyCelebrationOverlay.show(context);
                                        }
                                        context
                                            .read<GeebyCubit>()
                                            .toggleRecurringPaid(
                                              item,
                                              logTransaction: true,
                                            );
                                      },
                                      child: AnimatedContainer(
                                        duration:
                                            const Duration(milliseconds: 220),
                                        width: 30,
                                        height: 30,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: item.paidThisCycle
                                              ? GeebyColors.incomeDark
                                              : Colors.transparent,
                                          border: Border.all(
                                            color: item.paidThisCycle
                                                ? GeebyColors.incomeDark
                                                : Theme.of(context)
                                                    .colorScheme
                                                    .onSurface
                                                    .withValues(alpha: 0.3),
                                            width: 1.5,
                                          ),
                                        ),
                                        child: item.paidThisCycle
                                            ? const Icon(
                                                CupertinoIcons.checkmark_alt,
                                                size: 16,
                                                color: Colors.white,
                                              )
                                            : null,
                                      ),
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: GestureDetector(
                                        behavior: HitTestBehavior.opaque,
                                        onTap: () {
                                          HapticFeedback.selectionClick();
                                          _openAddSheet(context, existing: item);
                                        },
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              item.title,
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .titleMedium
                                                  ?.copyWith(
                                                    decoration: item.paidThisCycle
                                                        ? TextDecoration
                                                            .lineThrough
                                                        : null,
                                                  ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              en
                                                  ? '${item.provider} • Due day ${item.dueDay}'
                                                  : '${item.provider} • يستحق يوم ${item.dueDay}',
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
                                        Text(
                                          formatMoney(item.amount, isEnglish: en),
                                          style: TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 15,
                                            color: item.paidThisCycle
                                                ? GeebyColors.incomeDark
                                                : Theme.of(context)
                                                    .colorScheme
                                                    .onSurface,
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        GeebyEditDeleteActions(
                                          itemTitle: item.title,
                                          onEdit: () => _openAddSheet(
                                            context,
                                            existing: item,
                                          ),
                                          onDelete: () => context
                                              .read<GeebyCubit>()
                                              .deleteRecurringItem(item.id),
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

  void _openAddSheet(BuildContext context, {RecurringItem? existing}) {
    final en = GeebyStrings.of(context).isEnglish;
    final isEdit = existing != null;
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final amountCtrl = TextEditingController(
      text: existing != null ? existing.amount.toStringAsFixed(0) : '',
    );
    String kind = existing?.kind ?? 'installment';
    String provider = existing?.provider ?? 'ValU';
    int dueDay = existing?.dueDay ?? 15;
    final providers = en
        ? ['ValU', 'Credit Card', 'WE', 'Netflix', 'Rent', 'Other']
        : ['ValU', 'كريدت كارد', 'WE', 'Netflix', 'إيجار', 'أخرى'];
    if (!providers.contains(provider)) {
      providers.insert(0, provider);
    }

    showGeebyGlassSheet<void>(
      context: context,
      builder: (sheetCtx) => StatefulBuilder(
        builder: (ctx, setModalState) => LiquidGlassSheetContainer(
          title: isEdit
              ? (en ? 'Edit Commitment' : 'تعديل القسط / الاشتراك')
              : (en ? 'Add Bill or Subscription' : 'إضافة قسط أو اشتراك'),
          trailingAction: isEdit
              ? LiquidGlassCircleButton(
                  icon: CupertinoIcons.trash,
                  size: 32,
                  iconSize: 15,
                  iconColor: GeebyColors.expenseDark,
                  onTap: () {
                    context.read<GeebyCubit>().deleteRecurringItem(existing.id);
                    Navigator.pop(sheetCtx);
                  },
                )
              : null,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GeebySlidingSegment<String>(
                values: {
                  'installment': en ? 'Installment' : 'قسط',
                  'subscription': en ? 'Subscription' : 'اشتراك',
                  'bill': en ? 'Bill' : 'فاتورة',
                },
                selected: kind,
                onChanged: (v) => setModalState(() => kind = v),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: titleCtrl,
                      decoration: InputDecoration(
                        labelText: en
                            ? 'Name (e.g. Phone installment)'
                            : 'الاسم (مثلاً: قسط موبايل)',
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: amountCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        labelText: en ? 'Amount (EGP)' : 'المبلغ (ج.م)',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: providers.map((p) {
                  return GeebyPillChip(
                    label: p,
                    selected: provider == p,
                    onTap: () => setModalState(() => provider = p),
                  );
                }).toList(),
              ),
              const SizedBox(height: 8),
              GeebyCupertinoSliderRow(
                label: en ? 'Monthly Due Day' : 'يوم الاستحقاق كل شهر',
                valueLabel: en ? 'Day $dueDay' : 'يوم $dueDay',
                value: dueDay.toDouble(),
                min: 1,
                max: 28,
                divisions: 27,
                onChanged: (v) => setModalState(() => dueDay = v.round()),
              ),
              const SizedBox(height: 12),
              GeebyPrimaryButton(
                label: isEdit
                    ? (en ? 'Save Changes' : 'حفظ التعديل')
                    : (en ? 'Save Commitment' : 'حفظ الالتزام'),
                onPressed: () {
                  final amt = double.tryParse(
                        ArabicNormalizer.normalize(amountCtrl.text)
                            .replaceAll(',', '')
                            .trim(),
                      ) ??
                      0;
                  if (titleCtrl.text.trim().isEmpty || amt <= 0) return;
                  if (isEdit) {
                    context.read<GeebyCubit>().updateRecurringItem(
                          id: existing.id,
                          title: titleCtrl.text.trim(),
                          amount: amt,
                          dueDay: dueDay,
                          kind: kind,
                          provider: provider,
                        );
                  } else {
                    context.read<GeebyCubit>().addRecurringItem(
                          title: titleCtrl.text.trim(),
                          amount: amt,
                          dueDay: dueDay,
                          kind: kind,
                          provider: provider,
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
}

class _MiniPill extends StatelessWidget {
  const _MiniPill({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontSize: 11, color: color)),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}
