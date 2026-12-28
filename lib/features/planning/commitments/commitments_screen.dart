import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:geeby/core/data/database/geeby_database.dart';
import 'package:geeby/core/l10n/geeby_strings.dart';
import 'package:geeby/core/services/parser/arabic_normalizer.dart';
import 'package:geeby/core/theme/geeby_theme.dart';
import 'package:geeby/core/widgets/calm_animated_widgets.dart';
import 'package:geeby/core/widgets/geeby_animated_scenes.dart';
import 'package:geeby/core/widgets/ios_selection_widgets.dart';
import 'package:geeby/core/widgets/liquid_glass_widgets.dart';
import 'package:geeby/app/cubit/geeby_cubit.dart';
import 'package:geeby/app/cubit/geeby_state.dart';

class CommitmentsScreen extends StatelessWidget {
  const CommitmentsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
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
                  // Top Navigation Bar (1:1 Cairo Paper Bills & ValU)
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
                            en ? 'Bills & ValU' : 'الأقساط والفواتير',
                            style: GeebyTypography.serif(
                              size: 24,
                              weight: FontWeight.w700,
                              color: GeebyColors.ink(isDark),
                            ),
                          ),
                        ),
                        GestureDetector(
                          onTap: () {
                            HapticFeedback.lightImpact();
                            _openAddSheet(context);
                          },
                          child: Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: GeebyColors.ink(isDark),
                            ),
                            child: Icon(
                              CupertinoIcons.plus,
                              size: 19,
                              color: isDark
                                  ? GeebyColors.darkBg
                                  : GeebyColors.lightCard,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 2, 16, 40),
                      physics: const BouncingScrollPhysics(),
                      children: [
                        // Compact Cairo Paper Hero Summary Card (1:1)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 18,
                          ),
                          decoration: BoxDecoration(
                            color: GeebyColors.card(isDark),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: GeebyColors.border(isDark),
                              width: 1.0,
                            ),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      en
                                          ? 'Remaining This Month'
                                          : 'المتبقي هذا الشهر',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w500,
                                        color: GeebyColors.muted(isDark),
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    AnimatedAmountText(
                                      amount: state.unpaidCommitmentsTotal,
                                      blurred: state.privacyBlurEnabled,
                                      style: GeebyTypography.serif(
                                        size: 30,
                                        weight: FontWeight.w700,
                                        color: GeebyColors.ink(isDark),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: GeebyColors.terraTint(isDark),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  en
                                      ? '${state.recurringItems.where((r) => !r.paidThisCycle).length} due'
                                      : '${state.recurringItems.where((r) => !r.paidThisCycle).length} مستحق',
                                  style: GeebyTypography.mono(
                                    size: 11.5,
                                    weight: FontWeight.w600,
                                    color: GeebyColors.terra(isDark),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ).animate().fadeIn(duration: 300.ms).slideY(begin: 0.04),
                        const SizedBox(height: 20),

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
                                      ? 'Like ValU, credit card, internet, Netflix, or rent so we calculate your true free-to-spend money.'
                                      : 'زي ValU، كريدت كارد، فاتورة النت، Netflix أو الإيجار عشان نحسبلك الفلوس الحرة في جيبك.',
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ).animate().fadeIn(delay: 120.ms)
                        else
                          GeebyGroupedSection(
                            header: en
                                ? 'Upcoming Commitments'
                                : 'الالتزامات القادمة',
                            children: [
                              for (final item in state.recurringItems)
                                _CommitmentPaperRow(
                                  item: item,
                                  isDark: isDark,
                                  en: en,
                                  onTogglePaid: () {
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
                                  onTapRow: () {
                                    HapticFeedback.selectionClick();
                                    _openAddSheet(context, existing: item);
                                  },
                                  onDelete: () => context
                                      .read<GeebyCubit>()
                                      .deleteRecurringItem(item.id),
                                ),
                            ],
                          ).animate().fadeIn(delay: 80.ms).slideY(begin: 0.04),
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


class _CommitmentPaperRow extends StatelessWidget {
  const _CommitmentPaperRow({
    required this.item,
    required this.isDark,
    required this.en,
    required this.onTogglePaid,
    required this.onTapRow,
    required this.onDelete,
  });

  final RecurringItem item;
  final bool isDark;
  final bool en;
  final VoidCallback onTogglePaid;
  final VoidCallback onTapRow;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final isInstallment = item.kind == 'installment';
    final isSub = item.kind == 'subscription';
    final iconBg = item.paidThisCycle
        ? GeebyColors.sageTint(isDark)
        : isInstallment
            ? GeebyColors.terraTint(isDark)
            : GeebyColors.elevated(isDark);
    final iconColor = item.paidThisCycle
        ? GeebyColors.sage(isDark)
        : isInstallment
            ? GeebyColors.terra(isDark)
            : GeebyColors.ink(isDark);
    final icon = item.paidThisCycle
        ? CupertinoIcons.checkmark_alt
        : isInstallment
            ? CupertinoIcons.creditcard_fill
            : isSub
                ? CupertinoIcons.wifi
                : CupertinoIcons.bolt_fill;

    return Dismissible(
      key: ValueKey('rec_${item.id}'),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: AlignmentDirectional.centerEnd,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        color: GeebyColors.terra(isDark),
        child: const Icon(CupertinoIcons.trash_fill, color: Colors.white),
      ),
      onDismissed: (_) => onDelete(),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTapRow,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          child: Row(
            children: [
              GestureDetector(
                onTap: onTogglePaid,
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: iconBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, size: 18, color: iconColor),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: GeebyColors.ink(isDark),
                        decoration: item.paidThisCycle
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      en
                          ? 'Due Day ${item.dueDay} • ${item.provider}'
                          : 'يستحق يوم ${item.dueDay} • ${item.provider}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: GeebyColors.muted(isDark),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              GestureDetector(
                onTap: onTogglePaid,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: item.paidThisCycle
                        ? GeebyColors.sageTint(isDark)
                        : GeebyColors.elevated(isDark),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: item.paidThisCycle
                          ? GeebyColors.sage(isDark).withValues(alpha: 0.35)
                          : GeebyColors.border(isDark),
                    ),
                  ),
                  child: Text(
                    formatMoney(item.amount, isEnglish: en),
                    style: GeebyTypography.mono(
                      size: 12,
                      weight: FontWeight.w600,
                      color: item.paidThisCycle
                          ? GeebyColors.sage(isDark)
                          : GeebyColors.ink(isDark),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
