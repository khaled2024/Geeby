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

class DebtsSplitScreen extends StatefulWidget {
  const DebtsSplitScreen({super.key});

  @override
  State<DebtsSplitScreen> createState() => _DebtsSplitScreenState();
}

class _DebtsSplitScreenState extends State<DebtsSplitScreen> {
  String _tab = 'owed_to_me';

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
              final items = state.debtItems.where((d) {
                if (_tab == 'owed_to_me') return d.isOwedToMe;
                return !d.isOwedToMe;
              }).toList();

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
                                en ? 'Debts & Split' : 'ليك وعليك',
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w800,
                                    ),
                              ),
                              Text(
                                en ? 'ليك وعليك' : 'Debts & Split',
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
                              color: isDark
                                  ? GeebyColors.mintGlow
                                  : GeebyColors.emeraldDeep,
                            ),
                            child: Icon(
                              CupertinoIcons.plus,
                              size: 19,
                              color: isDark
                                  ? GeebyColors.emeraldDeep
                                  : Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
                    child: Row(
                      children: [
                        Expanded(
                          child: LiquidGlassCard(
                            borderRadius: 22,
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  en ? 'Owed to me' : 'ليك عند الناس',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: GeebyColors.incomeDark,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                AnimatedAmountText(
                                  amount: state.totalOwedToMe,
                                  blurred: state.privacyBlurEnabled,
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium!
                                      .copyWith(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w800,
                                      ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: LiquidGlassCard(
                            borderRadius: 22,
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  en ? 'I owe others' : 'عليك للناس',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: GeebyColors.expenseDark,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                AnimatedAmountText(
                                  amount: state.totalIOwe,
                                  blurred: state.privacyBlurEnabled,
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium!
                                      .copyWith(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w800,
                                      ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ).animate().fadeIn(duration: 340.ms).slideY(begin: 0.05),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
                    child: GeebySlidingSegment<String>(
                      values: {
                        'owed_to_me': en
                            ? 'Owed to me (${state.debtItems.where((d) => d.isOwedToMe).length})'
                            : 'ليك عند صحابك (${state.debtItems.where((d) => d.isOwedToMe).length})',
                        'i_owe': en
                            ? 'I owe (${state.debtItems.where((d) => !d.isOwedToMe).length})'
                            : 'عليك لصحابك (${state.debtItems.where((d) => !d.isOwedToMe).length})',
                      },
                      selected: _tab,
                      onChanged: (v) => setState(() => _tab = v),
                    ),
                  ),
                  Expanded(
                    child: items.isEmpty
                        ? Padding(
                            padding: const EdgeInsets.fromLTRB(20, 10, 20, 40),
                            child: Align(
                              alignment: Alignment.topCenter,
                              child: LiquidGlassCard(
                                borderRadius: 26,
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
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(20, 4, 20, 40),
                            physics: const BouncingScrollPhysics(),
                            itemCount: items.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 10),
                            itemBuilder: (context, i) {
                              final item = items[i];
                              final color = item.isOwedToMe
                                  ? GeebyColors.incomeDark
                                  : GeebyColors.expenseDark;
                              return LiquidGlassCard(
                                borderRadius: 20,
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  children: [
                                    Row(
                                      children: [
                                        CircleAvatar(
                                          radius: 21,
                                          backgroundColor: isDark
                                              ? color.withValues(alpha: 0.18)
                                              : (item.isOwedToMe
                                                  ? GeebyColors.emeraldTint
                                                  : GeebyColors.expenseTint),
                                          child: Text(
                                            item.personName.isNotEmpty
                                                ? item.personName[0]
                                                    .toUpperCase()
                                                : '?',
                                            style: TextStyle(
                                              color: color,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: GestureDetector(
                                            behavior: HitTestBehavior.opaque,
                                            onTap: () {
                                              HapticFeedback.selectionClick();
                                              _openAddSheet(
                                                context,
                                                existing: item,
                                              );
                                            },
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  item.personName,
                                                  style: Theme.of(context)
                                                      .textTheme
                                                      .titleMedium
                                                      ?.copyWith(
                                                        fontWeight:
                                                            FontWeight.w700,
                                                        decoration: item
                                                                .isSettled
                                                            ? TextDecoration
                                                                .lineThrough
                                                            : null,
                                                      ),
                                                ),
                                                if (item.reason.isNotEmpty)
                                                  Text(
                                                    item.reason,
                                                    style: Theme.of(context)
                                                        .textTheme
                                                        .bodySmall,
                                                  ),
                                              ],
                                            ),
                                          ),
                                        ),
                                        Text(
                                          '${item.isOwedToMe ? '+' : '-'}${formatMoney(item.amount, isEnglish: en)}',
                                          style: TextStyle(
                                            fontWeight: FontWeight.w800,
                                            fontSize: 15,
                                            color: color,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 12),
                                    Divider(
                                      height: 1,
                                      color: isDark
                                          ? GeebyColors.darkBorder
                                          : GeebyColors.lightBorder,
                                    ),
                                    const SizedBox(height: 10),
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        GestureDetector(
                                          onTap: () {
                                            HapticFeedback.lightImpact();
                                            context
                                                .read<GeebyCubit>()
                                                .settleDebtItem(item);
                                          },
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 14,
                                              vertical: 7,
                                            ),
                                            decoration: BoxDecoration(
                                              color: isDark
                                                  ? const Color(0xFF003824)
                                                  : GeebyColors.emeraldTint,
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                            ),
                                            child: Text(
                                              item.isSettled
                                                  ? (en
                                                      ? 'Settled ✓'
                                                      : 'تمت التسوية ✓')
                                                  : (en ? 'Settle' : 'تسوية'),
                                              style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w700,
                                                color: isDark
                                                    ? GeebyColors.mintGlow
                                                    : GeebyColors.onEmeraldTint,
                                              ),
                                            ),
                                          ),
                                        ),
                                        GeebyEditDeleteActions(
                                          itemTitle: item.personName,
                                          onEdit: () => _openAddSheet(
                                            context,
                                            existing: item,
                                          ),
                                          onDelete: () => context
                                              .read<GeebyCubit>()
                                              .deleteDebtItem(item.id),
                                        ),
                                      ],
                                    ),
                                  ],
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

  void _openAddSheet(BuildContext context, {DebtItem? existing}) {
    final en = GeebyStrings.of(context).isEnglish;
    final isEdit = existing != null;
    final nameCtrl = TextEditingController(text: existing?.personName ?? '');
    final amountCtrl = TextEditingController(
      text: existing != null ? existing.amount.toStringAsFixed(0) : '',
    );
    final reasonCtrl = TextEditingController(text: existing?.reason ?? '');
    bool owedToMe = existing?.isOwedToMe ?? (_tab == 'owed_to_me');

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
