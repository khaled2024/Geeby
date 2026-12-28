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

class DebtsSplitScreen extends StatefulWidget {
  const DebtsSplitScreen({super.key});

  @override
  State<DebtsSplitScreen> createState() => _DebtsSplitScreenState();
}

class _DebtsSplitScreenState extends State<DebtsSplitScreen> {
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
              final items = state.debtItems;

              return Column(
                children: [
                  // Header (1:1 Cairo Paper Debts & Split)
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
                            en ? 'Debts & Split' : 'ليك وعليك',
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
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
                    child: Row(
                      children: [
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: GeebyColors.sageTint(isDark),
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: GeebyColors.sage(isDark)
                                    .withValues(alpha: 0.25),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  en ? 'Owed to You' : 'ليك عند الناس',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: GeebyColors.sage(isDark),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                AnimatedAmountText(
                                  amount: state.totalOwedToMe,
                                  prefix: state.totalOwedToMe > 0 ? '+' : '',
                                  blurred: state.privacyBlurEnabled,
                                  style: GeebyTypography.serif(
                                    size: 22,
                                    weight: FontWeight.w700,
                                    color: GeebyColors.ink(isDark),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: GeebyColors.terraTint(isDark),
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: GeebyColors.terra(isDark)
                                    .withValues(alpha: 0.25),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  en ? 'You Owe' : 'عليك للناس',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: GeebyColors.terra(isDark),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                AnimatedAmountText(
                                  amount: state.totalIOwe,
                                  prefix: state.totalIOwe > 0 ? '-' : '',
                                  blurred: state.privacyBlurEnabled,
                                  style: GeebyTypography.serif(
                                    size: 22,
                                    weight: FontWeight.w700,
                                    color: GeebyColors.ink(isDark),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ).animate().fadeIn(duration: 320.ms).slideY(begin: 0.04),
                  ),
                  Expanded(
                    child: items.isEmpty
                        ? Padding(
                            padding: const EdgeInsets.fromLTRB(16, 6, 16, 40),
                            child: Align(
                              alignment: Alignment.topCenter,
                              child: LiquidGlassCard(
                                borderRadius: 22,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 24,
                                  vertical: 34,
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const GeebyAnimatedScene(
                                      kind: GeebySceneKind.debtsSplit,
                                      size: 112,
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      en
                                          ? 'No split balances here yet'
                                          : 'مفيش مبالغ مسجلة هنا حالياً',
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium,
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      en
                                          ? 'Track outings, shared bills, or loans with friends and settle them in one tap.'
                                          : 'سجّل الخروجات والمصاريف المشتركة مع صحابك وسوّيها بضغطة واحدة.',
                                      textAlign: TextAlign.center,
                                      style:
                                          Theme.of(context).textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                              ).animate().fadeIn(duration: 300.ms),
                            ),
                          )
                        : ListView(
                            padding: const EdgeInsets.fromLTRB(16, 2, 16, 40),
                            physics: const BouncingScrollPhysics(),
                            children: [
                              GeebyGroupedSection(
                                header: en ? 'Active Splits' : 'المبالغ النشطة',
                                children: [
                                  for (final item in items)
                                    _DebtSplitPaperRow(
                                      item: item,
                                      isDark: isDark,
                                      en: en,
                                      onTapRow: () {
                                        HapticFeedback.selectionClick();
                                        _openAddSheet(context, existing: item);
                                      },
                                      onToggleSettle: () {
                                        HapticFeedback.lightImpact();
                                        context
                                            .read<GeebyCubit>()
                                            .settleDebtItem(item);
                                      },
                                      onDelete: () => context
                                          .read<GeebyCubit>()
                                          .deleteDebtItem(item.id),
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

  void _openAddSheet(BuildContext context, {DebtItem? existing}) {
    final en = GeebyStrings.of(context).isEnglish;
    final isEdit = existing != null;
    final nameCtrl = TextEditingController(text: existing?.personName ?? '');
    final amountCtrl = TextEditingController(
      text: existing != null ? existing.amount.toStringAsFixed(0) : '',
    );
    final reasonCtrl = TextEditingController(text: existing?.reason ?? '');
    bool owedToMe = existing?.isOwedToMe ?? true;

    showGeebyGlassSheet<void>(
      context: context,
      builder: (sheetCtx) => StatefulBuilder(
        builder: (ctx, setModalState) => LiquidGlassSheetContainer(
          title: isEdit
              ? (en ? 'Edit Entry' : 'تعديل المبلغ')
              : (en ? 'Log Split / Debt' : 'تسجيل مبلغ (ليك / عليك)'),
          trailingAction: isEdit
              ? LiquidGlassCircleButton(
                  icon: CupertinoIcons.trash,
                  size: 32,
                  iconSize: 15,
                  iconColor: GeebyColors.expenseDark,
                  onTap: () {
                    context.read<GeebyCubit>().deleteDebtItem(existing.id);
                    Navigator.pop(sheetCtx);
                  },
                )
              : null,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              GeebySlidingSegment<bool>(
                values: {
                  true: en ? 'Owed to me' : 'ليك عنده',
                  false: en ? 'I owe them' : 'عليك له',
                },
                selected: owedToMe,
                onChanged: (v) => setModalState(() => owedToMe = v),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: nameCtrl,
                      decoration: InputDecoration(
                        labelText: en ? 'Person Name' : 'اسم الشخص',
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
              TextField(
                controller: reasonCtrl,
                decoration: InputDecoration(
                  labelText: en
                      ? 'Reason (e.g. Dinner / Outing / Tickets)'
                      : 'السبب (مثلاً: خروجة / غدا / تذاكر)',
                ),
              ),
              const SizedBox(height: 18),
              GeebyPrimaryButton(
                label: isEdit
                    ? (en ? 'Save Changes' : 'حفظ التعديل')
                    : (en ? 'Save' : 'حفظ'),
                onPressed: () {
                  final amt = double.tryParse(
                        ArabicNormalizer.normalize(amountCtrl.text)
                            .replaceAll(',', '')
                            .trim(),
                      ) ??
                      0;
                  if (nameCtrl.text.trim().isEmpty || amt <= 0) return;
                  if (isEdit) {
                    context.read<GeebyCubit>().updateDebtItem(
                          id: existing.id,
                          personName: nameCtrl.text.trim(),
                          amount: amt,
                          isOwedToMe: owedToMe,
                          reason: reasonCtrl.text.trim(),
                        );
                  } else {
                    context.read<GeebyCubit>().addDebtItem(
                          personName: nameCtrl.text.trim(),
                          amount: amt,
                          isOwedToMe: owedToMe,
                          reason: reasonCtrl.text.trim(),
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


class _DebtSplitPaperRow extends StatelessWidget {
  const _DebtSplitPaperRow({
    required this.item,
    required this.isDark,
    required this.en,
    required this.onTapRow,
    required this.onToggleSettle,
    required this.onDelete,
  });

  final DebtItem item;
  final bool isDark;
  final bool en;
  final VoidCallback onTapRow;
  final VoidCallback onToggleSettle;
  final VoidCallback onDelete;

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '?';
    if (parts.length == 1) {
      return parts.first.substring(0, parts.first.length.clamp(1, 2)).toUpperCase();
    }
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final owedToMe = item.isOwedToMe;
    final badgeBg = owedToMe
        ? GeebyColors.sageTint(isDark)
        : GeebyColors.terraTint(isDark);
    final badgeFg = owedToMe
        ? GeebyColors.sage(isDark)
        : GeebyColors.terra(isDark);
    final avatarBg = owedToMe
        ? GeebyColors.elevated(isDark)
        : GeebyColors.terraTint(isDark);
    final avatarFg = owedToMe
        ? GeebyColors.ink(isDark)
        : GeebyColors.terra(isDark);

    final statusSub = owedToMe
        ? (en ? 'Owes you' : 'ليك عنده')
        : (en ? 'You owe' : 'عليك ليه');
    final subtitle = item.reason.isNotEmpty
        ? '${item.reason} • $statusSub'
        : statusSub;

    return Dismissible(
      key: ValueKey('debt_${item.id}'),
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
              CircleAvatar(
                radius: 20,
                backgroundColor: avatarBg,
                child: Text(
                  _initials(item.personName),
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: avatarFg,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.personName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: GeebyColors.ink(isDark),
                        decoration: item.isSettled
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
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
                onTap: onToggleSettle,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: badgeBg,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: badgeFg.withValues(alpha: 0.30),
                    ),
                  ),
                  child: Text(
                    item.isSettled
                        ? (en ? 'Settled ✓' : 'تم ✓')
                        : '${owedToMe ? '+' : '-'}${formatMoney(item.amount, isEnglish: en)}',
                    style: GeebyTypography.mono(
                      size: 12,
                      weight: FontWeight.w600,
                      color: badgeFg,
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
