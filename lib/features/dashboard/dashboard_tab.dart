import 'dart:ui';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/database/geeby_database.dart';
import '../../core/l10n/geeby_strings.dart';
import '../../core/parser/parsed_transaction.dart';
import '../../core/theme/geeby_theme.dart';
import '../../core/widgets/calm_animated_widgets.dart';
import '../../core/widgets/geeby_animated_scenes.dart';
import '../../core/widgets/ios_selection_widgets.dart';
import '../../core/widgets/liquid_glass_widgets.dart';
import '../budgets/category_budgets_screen.dart';
import '../commitments/commitments_screen.dart';
import '../debts/debts_split_screen.dart';
import '../rules/smart_rules_screen.dart';
import '../savings/savings_goals_screen.dart';
import '../security/security_backup_screen.dart';
import '../tags/trips_tags_screen.dart';
import '../transactions/cubit/geeby_cubit.dart';
import '../transactions/cubit/geeby_state.dart';
import '../transactions/transaction_detail_sheet.dart';

class DashboardTab extends StatelessWidget {
  const DashboardTab({
    super.key,
    required this.onOpenTransactions,
    required this.onOpenSmartPaste,
    required this.onOpenManualAdd,
  });

  final VoidCallback onOpenTransactions;
  final VoidCallback onOpenSmartPaste;
  final VoidCallback onOpenManualAdd;

  (String text, IconData icon) _greeting(GeebyStrings s) {
    final h = DateTime.now().hour;
    if (h < 12) return (s.goodMorning, CupertinoIcons.sun_max_fill);
    if (h < 18) return (s.goodAfternoon, CupertinoIcons.sun_haze_fill);
    return (s.goodEvening, CupertinoIcons.moon_stars_fill);
  }

  List<FlSpot> _cumulativeSpots(GeebyState state) {
    final start = state.currentCycleStart;
    final days =
        (DateTime.now().difference(start).inDays + 1).clamp(2, 31).toInt();
    final daily = List<double>.filled(days, 0);
    for (final t in state.cycleTransactions) {
      if (t.status == 'confirmed' &&
          t.direction == TransactionDirection.expense.index) {
        final idx = t.timestamp.difference(start).inDays.clamp(0, days - 1);
        daily[idx] += t.amount;
      }
    }
    var run = 0.0;
    return [
      for (var i = 0; i < days; i++) FlSpot(i.toDouble(), run += daily[i]),
    ];
  }

  int _daysUntil(int dueDay) {
    final now = DateTime.now();
    if (dueDay >= now.day) return dueDay - now.day;
    final dim = DateTime(now.year, now.month + 1, 0).day;
    return dim - now.day + dueDay;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? GeebyColors.mintGlow : GeebyColors.emeraldPrimary;
    final s = GeebyStrings.of(context);
    final greeting = _greeting(s);

    return BlocBuilder<GeebyCubit, GeebyState>(
      builder: (context, state) {
        final recent = state.transactions.take(5).toList();
        final reviewItems = state.needsReviewTransactions;
        final upcoming = state.recurringItems
            .where((r) => !r.paidThisCycle)
            .toList()
          ..sort((a, b) =>
              _daysUntil(a.dueDay).compareTo(_daysUntil(b.dueDay)));

        return CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            // ── Pinned Collapsing Liquid Glass Header (Extends seamlessly behind Dynamic Island) ──
            SliverPersistentHeader(
              pinned: true,
              delegate: _GeebyScrollHeaderDelegate(
                topInset: MediaQuery.of(context).padding.top,
                appName: s.appName,
                greetingText: greeting.$1,
                greetingIcon: greeting.$2,
                monthlyExpenses: state.monthlyExpenses,
                privacyBlurred: state.privacyBlurEnabled,
                isDark: isDark,
                accent: accent,
                onToggleBlur: () =>
                    context.read<GeebyCubit>().togglePrivacyBlur(),
                onToggleTheme: () =>
                    context.read<GeebyCubit>().toggleThemeMode(),
              ),
            ),

            // ── Hero wallet card with live sparkline & Apple Card shimmer ──
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
                child: AppleCardAmbientShimmer(
                  borderRadius: 30,
                  child: _HeroCard(
                    state: state,
                    spots: _cumulativeSpots(state),
                    onEditBudget: () => _openQuickBudgetSheet(context),
                  ),
                )
                    .animate()
                    .fadeIn(duration: 480.ms)
                    .slideY(begin: 0.06, curve: Curves.easeOutCubic),
              ),
            ),

            // ── Safe-to-Spend Today Pill Card ──
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                child: Builder(
                  builder: (context) {
                    final s = GeebyStrings.of(context);
                    final dailyCap = state.dailySafeAllowance;
                    final usedRatio = dailyCap > 0
                        ? (state.todayExpensesEgp / dailyCap).clamp(0.0, 1.0)
                        : 0.0;
                    final safeColor = usedRatio >= 1.0
                        ? GeebyColors.expenseDark
                        : GeebyColors.incomeDark;

                    return LiquidGlassCard(
                      borderRadius: 22,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 42,
                            height: 42,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                CircularProgressIndicator(
                                  value: (1.0 - usedRatio).clamp(0.0, 1.0),
                                  strokeWidth: 4,
                                  backgroundColor:
                                      safeColor.withValues(alpha: 0.16),
                                  valueColor: AlwaysStoppedAnimation(safeColor),
                                ),
                                Icon(
                                  CupertinoIcons.shield_lefthalf_fill,
                                  size: 16,
                                  color: safeColor,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 13),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  s.safeTodayTitle,
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(fontWeight: FontWeight.w600),
                                ),
                                const SizedBox(height: 2),
                                AnimatedAmountText(
                                  amount: state.safeToSpendToday,
                                  blurred: state.privacyBlurEnabled,
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium!
                                      .copyWith(
                                        fontSize: 17,
                                        fontWeight: FontWeight.w800,
                                        color: safeColor,
                                      ),
                                ),
                                Text(
                                  '${s.dailyAllowance} ${formatMoney(dailyCap, isEnglish: s.isEnglish)} • ${s.spentToday} ${formatMoney(state.todayExpensesEgp, isEnglish: s.isEnglish)}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(
                                        fontSize: 11,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurface
                                            .withValues(alpha: 0.55),
                                      ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: accent.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '${state.daysRemainingInCycle} ${s.daysLeft}',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: accent,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ).animate().fadeIn(delay: 140.ms).slideY(begin: 0.05),
              ),
            ),

            // ── Quick actions rail ──
            SliverToBoxAdapter(
              child: SizedBox(
                height: 92,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  children: [
                    _ActionOrb(
                      icon: CupertinoIcons.doc_on_clipboard_fill,
                      label: s.actionPaste,
                      color: accent,
                      onTap: onOpenSmartPaste,
                    ),
                    _ActionOrb(
                      icon: CupertinoIcons.plus,
                      label: s.actionAdd,
                      color: GeebyColors.sandGold,
                      onTap: onOpenManualAdd,
                    ),
                    _ActionOrb(
                      icon: CupertinoIcons.calendar_today,
                      label: s.actionCommitments,
                      color: const Color(0xFFB583FF),
                      onTap: () =>
                          _push(context, const CommitmentsScreen()),
                    ),
                    _ActionOrb(
                      icon: CupertinoIcons.gauge,
                      label: s.actionBudgets,
                      color: const Color(0xFFFF9F6B),
                      onTap: () =>
                          _push(context, const CategoryBudgetsScreen()),
                    ),
                    _ActionOrb(
                      icon: CupertinoIcons.person_2_fill,
                      label: s.actionDebts,
                      color: GeebyColors.incomeDark,
                      onTap: () => _push(context, const DebtsSplitScreen()),
                    ),
                    _ActionOrb(
                      icon: CupertinoIcons.star_fill,
                      label: s.actionSavings,
                      color: GeebyColors.selfTransferDark,
                      onTap: () => _push(context, const SavingsGoalsScreen()),
                    ),
                    _ActionOrb(
                      icon: CupertinoIcons.airplane,
                      label: s.actionTrips,
                      color: const Color(0xFF00B4D8),
                      onTap: () => _push(context, const TripsTagsScreen()),
                    ),
                    _ActionOrb(
                      icon: CupertinoIcons.wand_stars,
                      label: s.actionRules,
                      color: const Color(0xFF9B5DE5),
                      onTap: () => _push(context, const SmartRulesScreen()),
                    ),
                    _ActionOrb(
                      icon: CupertinoIcons.lock_shield_fill,
                      label: s.actionSecurity,
                      color: GeebyColors.expenseDark,
                      onTap: () =>
                          _push(context, const SecurityBackupScreen()),
                    ),
                  ]
                      .animate(interval: 45.ms)
                      .fadeIn(delay: 200.ms, duration: 350.ms)
                      .slideX(begin: 0.15, curve: Curves.easeOutCubic),
                ),
              ),
            ),

            // ── Needs review banner ──
            if (reviewItems.isNotEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 6, 20, 14),
                  child: GestureDetector(
                    onTap: () => _openReviewSheet(context, reviewItems.first),
                    child: LiquidGlassCard(
                      borderRadius: 20,
                      padding: const EdgeInsets.all(14),
                      borderColor: (isDark
                              ? GeebyColors.reviewDark
                              : GeebyColors.reviewLight)
                          .withValues(alpha: 0.55),
                      child: Row(
                        children: [
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: (isDark
                                      ? GeebyColors.reviewDark
                                      : GeebyColors.reviewLight)
                                  .withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              CupertinoIcons.exclamationmark_circle_fill,
                              size: 20,
                              color: isDark
                                  ? GeebyColors.reviewDark
                                  : GeebyColors.reviewLight,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  s.needsReviewTitle(reviewItems.length),
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium
                                      ?.copyWith(fontSize: 14),
                                ),
                                Text(
                                  s.needsReviewSub,
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          Icon(s.forwardChevron, size: 16),
                        ],
                      ),
                    ),
                  ).animate().fadeIn(delay: 260.ms).slideY(begin: 0.06),
                ),
              ),

            // ── Upcoming commitments ──
            if (upcoming.isNotEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 6, 20, 14),
                  child: GestureDetector(
                    onTap: () => _push(context, const CommitmentsScreen()),
                    child: LiquidGlassCard(
                      borderRadius: 24,
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Icon(
                                CupertinoIcons.bell_fill,
                                size: 16,
                                color: GeebyColors.sandGold,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'الأقساط القادمة',
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium
                                      ?.copyWith(fontSize: 14.5),
                                ),
                              ),
                              Text(
                                'الكل',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: accent,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          for (final item in upcoming.take(2))
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 7),
                              child: Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 9,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: accent.withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(9),
                                    ),
                                    child: Text(
                                      _daysUntil(item.dueDay) == 0
                                          ? 'اليوم'
                                          : 'بعد ${_daysUntil(item.dueDay)} يوم',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: accent,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      item.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    formatMoney(item.amount),
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ).animate().fadeIn(delay: 300.ms).slideY(begin: 0.06),
                ),
              ),

            // ── Recent transactions ──
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(22, 4, 22, 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      s.recentTransactions,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    CupertinoButton(
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(0, 28),
                      onPressed: onOpenTransactions,
                      child: Text(
                        s.viewAll,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: accent,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            if (recent.isEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 120),
                  child: LiquidGlassCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 34,
                    ),
                    child: Column(
                      children: [
                        const GeebyAnimatedScene(
                          kind: GeebySceneKind.walletPulse,
                          size: 112,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          s.startFirstTxTitle,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          s.startFirstTxSub,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ).animate().fadeIn(delay: 280.ms),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 120),
                sliver: SliverToBoxAdapter(
                  child: TransactionGroup(
                    children: [
                      for (final tx in recent)
                        TransactionTileCard(
                          tx: tx,
                          blurred: state.privacyBlurEnabled,
                          onTap: () => _openReviewSheet(context, tx),
                        ),
                    ],
                  )
                      .animate()
                      .fadeIn(delay: 320.ms, duration: 400.ms)
                      .slideY(begin: 0.05),
                ),
              ),
          ],
        );
      },
    );
  }

  void _push(BuildContext context, Widget screen) {
    HapticFeedback.selectionClick();
    Navigator.of(context).push(
      CupertinoPageRoute<void>(
        builder: (_) => BlocProvider.value(
          value: context.read<GeebyCubit>(),
          child: screen,
        ),
      ),
    );
  }

  void _openQuickBudgetSheet(BuildContext context) {
    HapticFeedback.selectionClick();
    final en = GeebyStrings.of(context).isEnglish;
    showGeebyGlassSheet<void>(
      context: context,
      builder: (sheetCtx) => BlocProvider.value(
        value: context.read<GeebyCubit>(),
        child: BlocBuilder<GeebyCubit, GeebyState>(
          builder: (ctx, state) => LiquidGlassSheetContainer(
            title: en ? 'Billing Cycle & Budget' : 'تعديل الميزانية ودورة الشهر',
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                GeebyCupertinoSliderRow(
                  label: en ? 'Cycle Start (Salary Day)' : 'بداية الشهر (يوم المرتب)',
                  valueLabel: en
                      ? 'Day ${state.billingCycleStartDay}'
                      : 'يوم ${state.billingCycleStartDay}',
                  value: state.billingCycleStartDay.toDouble(),
                  min: 1,
                  max: 28,
                  divisions: 27,
                  onChanged: (v) =>
                      ctx.read<GeebyCubit>().setBillingCycleDay(v.round()),
                ),
                GeebyCupertinoSliderRow(
                  label: en ? 'Monthly Budget' : 'الميزانية الشهرية',
                  valueLabel: formatMoney(state.monthlyBudget, isEnglish: en),
                  value: state.monthlyBudget.clamp(3000, 60000),
                  min: 3000,
                  max: 60000,
                  divisions: 57,
                  onChanged: (v) =>
                      ctx.read<GeebyCubit>().setMonthlyBudget(v),
                ),
                const SizedBox(height: 12),
                GeebyPrimaryButton(
                  label: en ? 'Done' : 'تم',
                  onPressed: () => Navigator.pop(sheetCtx),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openReviewSheet(BuildContext context, Transaction tx) {
    showGeebyGlassSheet<void>(
      context: context,
      builder: (_) => BlocProvider.value(
        value: context.read<GeebyCubit>(),
        child: TransactionDetailSheet(tx: tx),
      ),
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({
    required this.state,
    required this.spots,
    required this.onEditBudget,
  });

  final GeebyState state;
  final List<FlSpot> spots;
  final VoidCallback onEditBudget;

  @override
  Widget build(BuildContext context) {
    final s = GeebyStrings.of(context);
    final mom = state.monthOverMonthChangePct;
    final remaining =
        (state.monthlyBudget - state.monthlyExpenses).clamp(0.0, 9999999.0);
    final over = state.budgetProgress > 0.85;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1A1F33), Color(0xFF101320)],
        ),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.10),
          width: 0.9,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0E1222).withValues(alpha: 0.22),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          s.monthlyExpenses,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.78),
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      if (mom != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                mom <= 0
                                    ? CupertinoIcons.arrow_down_right
                                    : CupertinoIcons.arrow_up_right,
                                size: 11,
                                color: mom <= 0
                                    ? const Color(0xFF7CF2C8)
                                    : const Color(0xFFFFB3BB),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '${mom.abs().toStringAsFixed(0)}%',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  AnimatedAmountText(
                    amount: state.monthlyExpenses,
                    blurred: state.privacyBlurEnabled,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 38,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.8,
                    ),
                  ),
                  const SizedBox(height: 6),
                  GestureDetector(
                    onTap: onEditBudget,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '${s.budget} ${formatMoney(state.monthlyBudget, isEnglish: s.isEnglish)} • ${s.day} ${state.billingCycleStartDay}',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.85),
                              fontSize: 11.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(width: 5),
                          Icon(
                            CupertinoIcons.pencil,
                            size: 11,
                            color: GeebyColors.sandGold,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  // live cumulative spending sparkline or calm zero-state hint
                  if (state.monthlyExpenses <= 0)
                    Container(
                      height: 54,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.06),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        s.emptySparklineHint,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.65),
                          fontSize: 11.5,
                        ),
                      ),
                    )
                  else
                    SizedBox(
                      height: 62,
                      child: LineChart(
                      LineChartData(
                        minY: 0,
                        gridData: const FlGridData(show: false),
                        titlesData: const FlTitlesData(show: false),
                        borderData: FlBorderData(show: false),
                        lineTouchData: const LineTouchData(enabled: false),
                        lineBarsData: [
                          LineChartBarData(
                            spots: spots,
                            isCurved: true,
                            curveSmoothness: 0.3,
                            barWidth: 3,
                            color: Colors.white,
                            dotData: const FlDotData(show: false),
                            belowBarData: BarAreaData(
                              show: true,
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.white.withValues(alpha: 0.30),
                                  Colors.white.withValues(alpha: 0.0),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      duration: const Duration(milliseconds: 900),
                      curve: Curves.easeOutCubic,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: state.budgetProgress),
                      duration: const Duration(milliseconds: 1000),
                      curve: Curves.easeOutCubic,
                      builder: (context, v, _) => LinearProgressIndicator(
                        value: v,
                        minHeight: 6,
                        backgroundColor: Colors.white.withValues(alpha: 0.18),
                        valueColor: AlwaysStoppedAnimation(
                          over ? const Color(0xFFFFB3BB) : GeebyColors.sandGold,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${s.remaining} ${formatMoney(remaining, isEnglish: s.isEnglish)}',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.8),
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        '${(state.budgetProgress * 100).toStringAsFixed(0)}%',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // glass stat strip
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.16),
                        width: 0.8,
                      ),
                    ),
                    child: Row(
                      children: [
                        _HeroStat(
                          label: s.income,
                          amount: state.monthlyIncome,
                          blurred: state.privacyBlurEnabled,
                          color: const Color(0xFF7CF2C8),
                        ),
                        _divider(),
                        _HeroStat(
                          label: s.selfTransfers,
                          amount: state.monthlySelfTransfers,
                          blurred: state.privacyBlurEnabled,
                          color: const Color(0xFF9CCBFF),
                        ),
                        _divider(),
                        _HeroStat(
                          label: s.freeToSpend,
                          amount: state.freeToSpendRemaining,
                          blurred: state.privacyBlurEnabled,
                          color: GeebyColors.sandGold,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
  }

  Widget _divider() => Container(
        width: 0.8,
        height: 30,
        color: Colors.white.withValues(alpha: 0.18),
      );
}

class _HeroStat extends StatelessWidget {
  const _HeroStat({
    required this.label,
    required this.amount,
    required this.blurred,
    required this.color,
  });

  final String label;
  final double amount;
  final bool blurred;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: color,
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          AnimatedAmountText(
            amount: amount,
            blurred: blurred,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionOrb extends StatefulWidget {
  const _ActionOrb({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  State<_ActionOrb> createState() => _ActionOrbState();
}

class _ActionOrbState extends State<_ActionOrb> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 14),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: () {
          HapticFeedback.lightImpact();
          widget.onTap();
        },
        child: AnimatedScale(
          scale: _pressed ? 0.9 : 1,
          duration: const Duration(milliseconds: 120),
          child: SizedBox(
            width: 68,
            child: Column(
              children: [
                Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        widget.color.withValues(alpha: isDark ? 0.30 : 0.22),
                        widget.color.withValues(alpha: isDark ? 0.12 : 0.08),
                      ],
                    ),
                    border: Border.all(
                      color: widget.color.withValues(alpha: 0.35),
                      width: 0.9,
                    ),
                  ),
                  child: Icon(widget.icon, size: 23, color: widget.color),
                ),
                const SizedBox(height: 7),
                Text(
                  widget.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GeebyScrollHeaderDelegate extends SliverPersistentHeaderDelegate {
  const _GeebyScrollHeaderDelegate({
    required this.topInset,
    required this.appName,
    required this.greetingText,
    required this.greetingIcon,
    required this.monthlyExpenses,
    required this.privacyBlurred,
    required this.isDark,
    required this.accent,
    required this.onToggleBlur,
    required this.onToggleTheme,
  });

  final double topInset;
  final String appName;
  final String greetingText;
  final IconData greetingIcon;
  final double monthlyExpenses;
  final bool privacyBlurred;
  final bool isDark;
  final Color accent;
  final VoidCallback onToggleBlur;
  final VoidCallback onToggleTheme;

  @override
  double get maxExtent => 78 + topInset;

  @override
  double get minExtent => 58 + topInset;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final t = (shrinkOffset / (maxExtent - minExtent)).clamp(0.0, 1.0);
    final smoothT = Curves.easeOutCubic.transform(t);
    final iconSize = lerpDouble(46, 34, smoothT)!;
    final titleSize = lerpDouble(24, 18, smoothT)!;
    final blurSigma = lerpDouble(0, 24, smoothT)!;

    final bgColor = isDark
        ? GeebyColors.darkBg.withValues(alpha: 0.78 * smoothT)
        : Colors.white.withValues(alpha: 0.84 * smoothT);
    final borderColor = isDark
        ? Colors.white.withValues(alpha: 0.10 * smoothT)
        : Colors.black.withValues(alpha: 0.06 * smoothT);

    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
        child: Container(
          padding: EdgeInsets.fromLTRB(
            20,
            topInset + lerpDouble(10, 6, smoothT)!,
            20,
            lerpDouble(12, 8, smoothT)!,
          ),
          decoration: BoxDecoration(
            color: bgColor,
            border: Border(
              bottom: BorderSide(color: borderColor, width: 0.7),
            ),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(lerpDouble(14, 10, smoothT)!),
                child: Image.asset(
                  'assets/icon/geeby_icon.png',
                  width: iconSize,
                  height: iconSize,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Greeting fades out smoothly as header collapses
                    if (smoothT < 0.85)
                      Opacity(
                        opacity: (1.0 - (smoothT / 0.85)).clamp(0.0, 1.0),
                        child: SizedBox(
                          height: lerpDouble(18, 0, smoothT),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                greetingIcon,
                                size: 12.5,
                                color: GeebyColors.sandGold,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                greetingText,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface
                                          .withValues(alpha: 0.6),
                                    ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    Row(
                      children: [
                        Text(
                          appName,
                          style: Theme.of(context)
                              .textTheme
                              .headlineSmall
                              ?.copyWith(
                                fontSize: titleSize,
                                fontWeight: FontWeight.w800,
                              ),
                        ),
                        // Compact live monthly spend pill glides in when scrolled!
                        if (smoothT > 0.25) ...[
                          const SizedBox(width: 8),
                          Opacity(
                            opacity:
                                ((smoothT - 0.25) / 0.75).clamp(0.0, 1.0),
                            child: Transform.translate(
                              offset: Offset(0, (1.0 - smoothT) * 8),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: accent.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: AnimatedAmountText(
                                  amount: monthlyExpenses,
                                  blurred: privacyBlurred,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    color: accent,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              LiquidGlassCircleButton(
                size: lerpDouble(38, 34, smoothT)!,
                iconSize: lerpDouble(17, 15.5, smoothT)!,
                icon: privacyBlurred
                    ? CupertinoIcons.eye_slash_fill
                    : CupertinoIcons.eye_fill,
                onTap: onToggleBlur,
              ),
              const SizedBox(width: 8),
              LiquidGlassCircleButton(
                size: lerpDouble(38, 34, smoothT)!,
                iconSize: lerpDouble(17, 15.5, smoothT)!,
                icon: isDark
                    ? CupertinoIcons.sun_max_fill
                    : CupertinoIcons.moon_stars_fill,
                onTap: onToggleTheme,
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _GeebyScrollHeaderDelegate oldDelegate) {
    return oldDelegate.topInset != topInset ||
        oldDelegate.appName != appName ||
        oldDelegate.monthlyExpenses != monthlyExpenses ||
        oldDelegate.privacyBlurred != privacyBlurred ||
        oldDelegate.isDark != isDark ||
        oldDelegate.greetingText != greetingText;
  }
}
