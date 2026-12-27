import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../core/database/geeby_database.dart';
import '../../core/l10n/geeby_strings.dart';
import '../../core/parser/parsed_transaction.dart';
import '../../core/theme/geeby_theme.dart';
import '../../core/widgets/calm_animated_widgets.dart';
import '../../core/widgets/geeby_animated_scenes.dart';
import '../../core/widgets/liquid_glass_widgets.dart';
import 'cubit/geeby_cubit.dart';
import 'cubit/geeby_state.dart';
import 'transaction_detail_sheet.dart';

class TransactionsTab extends StatefulWidget {
  const TransactionsTab({super.key});

  @override
  State<TransactionsTab> createState() => _TransactionsTabState();
}

class _TransactionsTabState extends State<TransactionsTab> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';
  String _filter = 'all';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _clearFilters() {
    HapticFeedback.selectionClick();
    _searchCtrl.clear();
    setState(() {
      _query = '';
      _filter = 'all';
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? GeebyColors.mintGlow : GeebyColors.emeraldPrimary;
    final s = GeebyStrings.of(context);

    return BlocBuilder<GeebyCubit, GeebyState>(
      builder: (context, state) {
        final filtered = state.transactions.where((tx) {
          if (_filter == 'expense' &&
              tx.direction != TransactionDirection.expense.index) {
            return false;
          }
          if (_filter == 'self_transfer' &&
              tx.direction != TransactionDirection.selfTransfer.index) {
            return false;
          }
          if (_filter == 'income' &&
              tx.direction != TransactionDirection.income.index) {
            return false;
          }
          if (_filter == 'review' && tx.status != 'needs_review') {
            return false;
          }
          if (_query.trim().isNotEmpty) {
            final q = _query.trim().toLowerCase();
            final hay =
                '${tx.merchantOrRecipient ?? ''} ${tx.sourceName} ${tx.rawText} ${tx.amount}'
                    .toLowerCase();
            return hay.contains(q);
          }
          return true;
        }).toList();

        var filteredExpense = 0.0;
        var filteredIncome = 0.0;
        var filteredSelf = 0.0;
        for (final tx in filtered) {
          if (tx.status != 'confirmed') continue;
          if (tx.direction == TransactionDirection.expense.index) {
            filteredExpense += tx.amount;
          } else if (tx.direction == TransactionDirection.income.index) {
            filteredIncome += tx.amount;
          } else if (tx.direction == TransactionDirection.selfTransfer.index) {
            filteredSelf += tx.amount;
          }
        }

        // Group transactions by calendar day
        final grouped = <DateTime, List<Transaction>>{};
        for (final tx in filtered) {
          final dayKey =
              DateTime(tx.timestamp.year, tx.timestamp.month, tx.timestamp.day);
          grouped.putIfAbsent(dayKey, () => []).add(tx);
        }
        final days = grouped.keys.toList()..sort((a, b) => b.compareTo(a));
        final reviewCount = state.needsReviewTransactions.length;

        return CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            // ── Editorial Header ──
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  20,
                  MediaQuery.of(context).padding.top + 14,
                  20,
                  14,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.accountsLog,
                            style:
                                Theme.of(context).textTheme.bodySmall?.copyWith(
                                      fontSize: 12.5,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface
                                          .withValues(alpha: 0.58),
                                    ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            s.transactionsTitle,
                            style: Theme.of(context)
                                .textTheme
                                .headlineSmall
                                ?.copyWith(
                                  fontSize: 26,
                                  fontWeight: FontWeight.w800,
                                ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: accent.withValues(alpha: 0.28),
                          width: 0.8,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            CupertinoIcons.layers_alt_fill,
                            size: 14,
                            color: accent,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            s.txCountLabel(filtered.length),
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: accent,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ).animate().fadeIn(duration: 340.ms).slideY(begin: -0.05),
              ),
            ),

            // ── Clean Liquid Glass Cashflow Strip ──
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
                child: LiquidGlassCard(
                  borderRadius: 24,
                  blur: 22,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 16,
                  ),
                  child: Row(
                    children: [
                      _SummaryCol(
                        label: s.expenses,
                        amount: filteredExpense,
                        blurred: state.privacyBlurEnabled,
                        dotColor: isDark
                            ? GeebyColors.expenseDark
                            : GeebyColors.expenseLight,
                      ),
                      _verticalDivider(context),
                      _SummaryCol(
                        label: s.income,
                        amount: filteredIncome,
                        blurred: state.privacyBlurEnabled,
                        dotColor: isDark
                            ? GeebyColors.incomeDark
                            : GeebyColors.incomeLight,
                      ),
                      _verticalDivider(context),
                      _SummaryCol(
                        label: s.selfTransfers,
                        amount: filteredSelf,
                        blurred: state.privacyBlurEnabled,
                        dotColor: isDark
                            ? GeebyColors.selfTransferDark
                            : GeebyColors.selfTransferLight,
                      ),
                    ],
                  ),
                )
                    .animate()
                    .fadeIn(delay: 50.ms, duration: 340.ms)
                    .slideY(begin: 0.04),
              ),
            ),

            // ── Spotlight Search Pill & Clean Filter Tabs ──
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                child: Column(
                  children: [
                    Container(
                      height: 44,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.07)
                            : Colors.black.withValues(alpha: 0.045),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            CupertinoIcons.search,
                            size: 17,
                            color: Theme.of(context)
                                .colorScheme
                                .onSurface
                                .withValues(alpha: 0.45),
                          ),
                          const SizedBox(width: 9),
                          Expanded(
                            child: TextField(
                              controller: _searchCtrl,
                              onChanged: (v) => setState(() => _query = v),
                              style: const TextStyle(fontSize: 14),
                              decoration: InputDecoration(
                                filled: false,
                                isDense: true,
                                hintText: s.searchHint,
                                hintStyle: TextStyle(
                                  fontSize: 13.5,
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurface
                                      .withValues(alpha: 0.42),
                                ),
                                contentPadding: EdgeInsets.zero,
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                              ),
                            ),
                          ),
                          if (_query.isNotEmpty)
                            GestureDetector(
                              onTap: () {
                                HapticFeedback.selectionClick();
                                _searchCtrl.clear();
                                setState(() => _query = '');
                              },
                              child: Icon(
                                CupertinoIcons.xmark_circle_fill,
                                size: 17,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurface
                                    .withValues(alpha: 0.4),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      child: Row(
                        children: [
                          _FilterChipItem(
                            label: s.all,
                            color: accent,
                            selected: _filter == 'all',
                            onTap: () => setState(() => _filter = 'all'),
                          ),
                          _FilterChipItem(
                            label: s.expenses,
                            color: isDark
                                ? GeebyColors.expenseDark
                                : GeebyColors.expenseLight,
                            selected: _filter == 'expense',
                            onTap: () => setState(() => _filter = 'expense'),
                          ),
                          _FilterChipItem(
                            label: s.income,
                            color: isDark
                                ? GeebyColors.incomeDark
                                : GeebyColors.incomeLight,
                            selected: _filter == 'income',
                            onTap: () => setState(() => _filter = 'income'),
                          ),
                          _FilterChipItem(
                            label: s.selfTransfers,
                            color: isDark
                                ? GeebyColors.selfTransferDark
                                : GeebyColors.selfTransferLight,
                            selected: _filter == 'self_transfer',
                            onTap: () =>
                                setState(() => _filter = 'self_transfer'),
                          ),
                          if (reviewCount > 0 || _filter == 'review')
                            _FilterChipItem(
                              label: s.review,
                              badge: reviewCount > 0 ? '$reviewCount' : null,
                              color: isDark
                                  ? GeebyColors.reviewDark
                                  : GeebyColors.reviewLight,
                              selected: _filter == 'review',
                              onTap: () => setState(() => _filter = 'review'),
                            ),
                        ],
                      ),
                    ),
                  ],
                ).animate().fadeIn(delay: 90.ms, duration: 340.ms),
              ),
            ),

            // ── Day-Grouped Timeline or Rich Empty State ──
            if (days.isEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 120),
                  child: LiquidGlassCard(
                    borderRadius: 26,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 40,
                    ),
                    child: Column(
                      children: [
                        const GeebyAnimatedScene(
                          kind: GeebySceneKind.chartWave,
                          size: 108,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          s.noMatchingTx,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _query.isNotEmpty || _filter != 'all'
                              ? (s.isEnglish
                                  ? 'Try changing your search or clearing filters'
                                  : 'جرّب تغيير كلمة البحث أو عرض كل الفئات')
                              : s.startFirstTxSub,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurface
                                    .withValues(alpha: 0.58),
                              ),
                        ),
                        if (_query.isNotEmpty || _filter != 'all') ...[
                          const SizedBox(height: 16),
                          CupertinoButton(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 8,
                            ),
                            minimumSize: const Size(0, 34),
                            color: accent.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(999),
                            onPressed: _clearFilters,
                            child: Text(
                              s.resetFilters,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: accent,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ).animate().fadeIn(duration: 300.ms),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 2, 20, 118),
                sliver: SliverList.builder(
                  itemCount: days.length,
                  itemBuilder: (context, index) {
                    final day = days[index];
                    final items = grouped[day]!;
                    final dayExpense = items
                        .where((t) =>
                            t.status == 'confirmed' &&
                            t.direction == TransactionDirection.expense.index)
                        .fold(0.0, (s, t) => s + t.amount);
                    final dayIncome = items
                        .where((t) =>
                            t.status == 'confirmed' &&
                            t.direction == TransactionDirection.income.index)
                        .fold(0.0, (s, t) => s + t.amount);

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // ── Minimalist iOS Editorial Day Section Header ──
                          Padding(
                            padding: const EdgeInsets.fromLTRB(6, 0, 6, 8),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Row(
                                    children: [
                                      Text(
                                        _formatDayHeader(day, s),
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall
                                            ?.copyWith(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w700,
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .onSurface
                                                  .withValues(alpha: 0.68),
                                            ),
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        '(${items.length})',
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w600,
                                          color: Theme.of(context)
                                              .colorScheme
                                              .onSurface
                                              .withValues(alpha: 0.36),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (dayIncome > 0) ...[
                                  Text(
                                    '+${formatMoney(dayIncome, isEnglish: s.isEnglish)}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: isDark
                                          ? GeebyColors.incomeDark
                                          : GeebyColors.incomeLight,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                  if (dayExpense > 0) const SizedBox(width: 8),
                                ],
                                if (dayExpense > 0)
                                  Text(
                                    '-${formatMoney(dayExpense, isEnglish: s.isEnglish)}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface
                                          .withValues(alpha: 0.55),
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(24),
                            child: TransactionGroup(
                              children: [
                                for (final tx in items)
                                  Dismissible(
                                    key: ValueKey('tx_${tx.id}'),
                                    direction: DismissDirection.horizontal,
                                    background: Container(
                                      alignment:
                                          AlignmentDirectional.centerStart,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 20,
                                      ),
                                      color: GeebyColors.selfTransferLight
                                          .withValues(alpha: 0.90),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(
                                            CupertinoIcons
                                                .arrow_right_arrow_left,
                                            color: Colors.white,
                                            size: 17,
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            s.selfTransfers,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    secondaryBackground: Container(
                                      alignment: AlignmentDirectional.centerEnd,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 20,
                                      ),
                                      color: GeebyColors.expenseDark
                                          .withValues(alpha: 0.90),
                                      child: const Icon(
                                        CupertinoIcons.trash_fill,
                                        color: Colors.white,
                                        size: 19,
                                      ),
                                    ),
                                    confirmDismiss: (direction) async {
                                      if (direction ==
                                          DismissDirection.startToEnd) {
                                        HapticFeedback.lightImpact();
                                        await context
                                            .read<GeebyCubit>()
                                            .confirmReviewTransaction(
                                              tx: tx,
                                              amount: tx.amount,
                                              direction: TransactionDirection
                                                  .selfTransfer,
                                              categoryId: 'self_transfer',
                                              learnRule: true,
                                            );
                                        return false;
                                      }
                                      return await showCupertinoDialog<bool>(
                                            context: context,
                                            builder: (dialogCtx) =>
                                                CupertinoAlertDialog(
                                              title: Text(
                                                s.isEnglish
                                                    ? 'Delete transaction?'
                                                    : 'حذف المعاملة؟',
                                              ),
                                              content: Text(
                                                s.isEnglish
                                                    ? 'This ${formatMoney(tx.amount, currency: tx.currency, isEnglish: true)} transaction will be permanently deleted.'
                                                    : 'سيتم حذف معاملة بقيمة ${formatMoney(tx.amount, currency: tx.currency)} نهائياً.',
                                              ),
                                              actions: [
                                                CupertinoDialogAction(
                                                  onPressed: () =>
                                                      Navigator.pop(
                                                    dialogCtx,
                                                    false,
                                                  ),
                                                  child: Text(
                                                    s.isEnglish
                                                        ? 'Cancel'
                                                        : 'إلغاء',
                                                  ),
                                                ),
                                                CupertinoDialogAction(
                                                  isDestructiveAction: true,
                                                  onPressed: () =>
                                                      Navigator.pop(
                                                    dialogCtx,
                                                    true,
                                                  ),
                                                  child: Text(
                                                    s.isEnglish
                                                        ? 'Delete'
                                                        : 'حذف',
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ) ??
                                          false;
                                    },
                                    onDismissed: (_) {
                                      HapticFeedback.mediumImpact();
                                      context
                                          .read<GeebyCubit>()
                                          .deleteTransaction(tx.id);
                                    },
                                    child: TransactionTileCard(
                                      tx: tx,
                                      blurred: state.privacyBlurEnabled,
                                      onTap: () => _openDetail(context, tx),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    )
                        .animate()
                        .fadeIn(
                          delay: (50 * index.clamp(0, 6)).ms,
                          duration: 340.ms,
                        )
                        .slideY(begin: 0.05, end: 0);
                  },
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _verticalDivider(BuildContext context) => Container(
        width: 0.8,
        height: 30,
        color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.09),
      );

  String _formatDayHeader(DateTime day, GeebyStrings s) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    if (day == today) return s.today;
    if (day == yesterday) return s.yesterday;
    return DateFormat('EEEE, d MMMM', s.localeTag).format(day);
  }

  void _openDetail(BuildContext context, Transaction tx) {
    showGeebyGlassSheet<void>(
      context: context,
      builder: (_) => BlocProvider.value(
        value: context.read<GeebyCubit>(),
        child: TransactionDetailSheet(tx: tx),
      ),
    );
  }
}

class _SummaryCol extends StatelessWidget {
  const _SummaryCol({
    required this.label,
    required this.amount,
    required this.blurred,
    required this.dotColor,
  });

  final String label;
  final double amount;
  final bool blurred;
  final Color dotColor;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: dotColor,
                ),
              ),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.56),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          AnimatedAmountText(
            amount: amount,
            blurred: blurred,
            style: Theme.of(context).textTheme.titleSmall!.copyWith(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
          ),
        ],
      ),
    );
  }
}

class _FilterChipItem extends StatelessWidget {
  const _FilterChipItem({
    required this.label,
    required this.color,
    required this.selected,
    required this.onTap,
    this.badge,
  });

  final String label;
  final Color color;
  final bool selected;
  final VoidCallback onTap;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final activeBg = isDark ? Colors.white : const Color(0xFF141824);
    final activeFg = isDark ? const Color(0xFF111420) : Colors.white;

    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 7),
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: selected
                ? activeBg
                : (isDark
                    ? Colors.white.withValues(alpha: 0.06)
                    : Colors.black.withValues(alpha: 0.045)),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                  color: selected
                      ? activeFg
                      : Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withValues(alpha: 0.72),
                ),
              ),
              if (badge != null) ...[
                const SizedBox(width: 6),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                  decoration: BoxDecoration(
                    color: selected
                        ? color
                        : color.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    badge!,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      color: selected ? Colors.white : color,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
