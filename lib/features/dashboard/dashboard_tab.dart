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
    required this.onOpenAskAi,
  });

  final VoidCallback onOpenTransactions;
  final VoidCallback onOpenSmartPaste;
  final VoidCallback onOpenManualAdd;
  final VoidCallback onOpenAskAi;

  (String text, IconData icon) _greeting(GeebyStrings s) {
    final h = DateTime.now().hour;
    if (h < 12) return (s.goodMorning, CupertinoIcons.sun_max_fill);
    if (h < 18) return (s.goodAfternoon, CupertinoIcons.sun_haze_fill);
    return (s.goodEvening, CupertinoIcons.moon_stars_fill);
  }

  List<FlSpot> _cumulativeSpots(GeebyState state) {
    final start = state.currentCycleStart;
    final days = (DateTime.now().difference(start).inDays + 1)
        .clamp(2, 31)
        .toInt();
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
    final accent = GeebyColors.terra(isDark);
    final s = GeebyStrings.of(context);
    final greeting = _greeting(s);

    return BlocBuilder<GeebyCubit, GeebyState>(
      builder: (context, state) {
        final recent = state.transactions.take(5).toList();
        final reviewItems = state.needsReviewTransactions;
        final upcoming =
            state.recurringItems.where((r) => !r.paidThisCycle).toList()..sort(
              (a, b) => _daysUntil(a.dueDay).compareTo(_daysUntil(b.dueDay)),
            );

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

            // ── Hero Obsidian Card (1:1 Stitch Quiet Luxury) ──
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
                child:
                    _HeroCard(
                          state: state,
                          spots: _cumulativeSpots(state),
                          onEditBudget: () => _openQuickBudgetSheet(context),
                        )
                        .animate()
                        .fadeIn(duration: 320.ms)
                        .slideY(begin: 0.04, curve: Curves.easeOutCubic),
              ),
            ),

            // ── Safe-to-Spend Today (Cairo Paper Sage-Tinted Card 1:1) ──
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                child:
                    Builder(
                          builder: (context) {
                            final s = GeebyStrings.of(context);
                            final sage = GeebyColors.sage(isDark);
                            final sageBg = GeebyColors.sageTint(isDark);

                            return Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 16,
                              ),
                              decoration: BoxDecoration(
                                color: sageBg,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: sage.withValues(alpha: 0.25),
                                  width: 1.0,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          s.safeTodayTitle,
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w600,
                                            color: sage,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        AnimatedAmountText(
                                          amount: state.safeToSpendToday,
                                          blurred: state.privacyBlurEnabled,
                                          style: GeebyTypography.serif(
                                            size: 24,
                                            weight: FontWeight.w700,
                                            color: GeebyColors.ink(isDark),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 7,
                                    ),
                                    decoration: BoxDecoration(
                                      color: GeebyColors.card(isDark),
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(
                                        color: sage.withValues(alpha: 0.28),
                                        width: 1.0,
                                      ),
                                    ),
                                    child: Text(
                                      '${state.daysRemainingInCycle} ${s.daysLeft}',
                                      style: GeebyTypography.mono(
                                        size: 11.5,
                                        weight: FontWeight.w600,
                                        color: sage,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        )
                        .animate()
                        .fadeIn(delay: 110.ms, duration: 360.ms)
                        .slideY(begin: 0.04),
              ),
            ),

            // ── Quick actions rail (Cairo Paper Rounded Square Cards) ──
            SliverToBoxAdapter(
              child: SizedBox(
                height: 84,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children:
                      [
                            _ActionOrb(
                              icon: CupertinoIcons.doc_on_clipboard_fill,
                              label: s.actionPaste,
                              color: GeebyColors.terra(isDark),
                              onTap: onOpenSmartPaste,
                            ),
                            _ActionOrb(
                              icon: CupertinoIcons.chat_bubble_2_fill,
                              label: s.isEnglish ? 'Ask Money' : 'اسأل فلوسك',
                              color: GeebyColors.sage(isDark),
                              onTap: onOpenAskAi,
                            ),
                            _ActionOrb(
                              icon: CupertinoIcons.calendar_today,
                              label: s.actionCommitments,
                              color: GeebyColors.amber(isDark),
                              onTap: () =>
                                  _push(context, const CommitmentsScreen()),
                            ),
                            _ActionOrb(
                              icon: CupertinoIcons.gauge,
                              label: s.actionBudgets,
                              color: GeebyColors.sage(isDark),
                              onTap: () =>
                                  _push(context, const CategoryBudgetsScreen()),
                            ),
                            _ActionOrb(
                              icon: CupertinoIcons.person_2_fill,
                              label: s.actionDebts,
                              color: GeebyColors.cobalt(isDark),
                              onTap: () =>
                                  _push(context, const DebtsSplitScreen()),
                            ),
                            _ActionOrb(
                              icon: CupertinoIcons.star_fill,
                              label: s.actionSavings,
                              color: GeebyColors.sage(isDark),
                              onTap: () =>
                                  _push(context, const SavingsGoalsScreen()),
                            ),
                            _ActionOrb(
                              icon: CupertinoIcons.airplane,
                              label: s.actionTrips,
                              color: GeebyColors.terra(isDark),
                              onTap: () =>
                                  _push(context, const TripsTagsScreen()),
                            ),
                            _ActionOrb(
                              icon: CupertinoIcons.wand_stars,
                              label: s.actionRules,
                              color: GeebyColors.cobalt(isDark),
                              onTap: () =>
                                  _push(context, const SmartRulesScreen()),
                            ),
                            _ActionOrb(
                              icon: CupertinoIcons.lock_shield_fill,
                              label: s.actionSecurity,
                              color: GeebyColors.amber(isDark),
                              onTap: () =>
                                  _push(context, const SecurityBackupScreen()),
                            ),
                          ]
                          .animate(interval: 40.ms)
                          .fadeIn(delay: 160.ms, duration: 360.ms)
                          .slideY(begin: 0.06, curve: Curves.easeOutCubic),
                ),
              ),
            ),

            // ── Needs review banner (Stitch Warm Champagne #FFEEDA) ──
            if (reviewItems.isNotEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 14),
                  child: GestureDetector(
                    onTap: () => _openReviewSheet(context, reviewItems.first),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: GeebyColors.amberTint(isDark),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: GeebyColors.sandGold.withValues(alpha: 0.35),
                          width: 0.9,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: isDark
                                  ? Colors.white.withValues(alpha: 0.12)
                                  : Colors.white,
                            ),
                            child: Icon(
                              CupertinoIcons.chat_bubble_text_fill,
                              size: 18,
                              color: isDark
                                  ? GeebyColors.sandGold
                                  : GeebyColors.onGoldTint,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  s.needsReviewTitle(reviewItems.length),
                                  style: Theme.of(context).textTheme.titleSmall
                                      ?.copyWith(
                                        fontWeight: FontWeight.w700,
                                        color: isDark
                                            ? GeebyColors.sandGold
                                            : GeebyColors.onGoldTint,
                                      ),
                                ),
                                Text(
                                  s.needsReviewSub,
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(
                                        color:
                                            (isDark
                                                    ? Colors.white
                                                    : GeebyColors.onGoldTint)
                                                .withValues(alpha: 0.78),
                                      ),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            s.forwardChevron,
                            size: 16,
                            color: isDark
                                ? GeebyColors.sandGold
                                : GeebyColors.onGoldTint,
                          ),
                        ],
                      ),
                    ),
                  ).animate().fadeIn(delay: 200.ms).slideY(begin: 0.04),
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
                                  s.upcomingCommitments,
                                  style: Theme.of(context).textTheme.titleMedium
                                      ?.copyWith(fontSize: 14.5),
                                ),
                              ),
                              Text(
                                s.all,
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
                                          ? s.today
                                          : s.inDays(_daysUntil(item.dueDay)),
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
                                    formatMoney(
                                      item.amount,
                                      isEnglish: s.isEnglish,
                                    ),
                                    style: GeebyTypography.mono(
                                      size: 13,
                                      weight: FontWeight.w600,
                                      color: GeebyColors.ink(isDark),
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
                      style: GeebyTypography.serif(
                        size: 18,
                        weight: FontWeight.w700,
                        color: GeebyColors.ink(isDark),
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
                  child:
                      TransactionGroup(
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
            title: en
                ? 'Billing Cycle & Budget'
                : 'تعديل الميزانية ودورة الشهر',
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                GeebyCupertinoSliderRow(
                  label: en
                      ? 'Cycle Start (Salary Day)'
                      : 'بداية الشهر (يوم المرتب)',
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
                  onChanged: (v) => ctx.read<GeebyCubit>().setMonthlyBudget(v),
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final s = GeebyStrings.of(context);
    final remaining = (state.monthlyBudget - state.monthlyExpenses).clamp(
      0.0,
      9999999.0,
    );
    final pctUsed = (state.budgetProgress * 100).clamp(0.0, 999.0);
    final terra = GeebyColors.terra(isDark);
    final terraTint = GeebyColors.terraTint(isDark);

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
      decoration: BoxDecoration(
        color: GeebyColors.card(isDark),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: GeebyColors.border(isDark), width: 1.0),
        boxShadow: [
          BoxShadow(
            color: GeebyColors.emeraldDeep.withValues(
              alpha: isDark ? 0.22 : 0.04,
            ),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Row 1: Editorial uppercase label on start, Terracotta budget pill on end
          Row(
            children: [
              Expanded(
                child: Text(
                  s.monthlyExpenses.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: GeebyColors.muted(isDark),
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: s.isEnglish ? 0.7 : 0,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: onEditBudget,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: terraTint,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '${s.budget} ${formatMoney(state.monthlyBudget, isEnglish: s.isEnglish)} • ${s.day} ${state.billingCycleStartDay}',
                    style: GeebyTypography.mono(
                      size: 10.5,
                      weight: FontWeight.w600,
                      color: terra,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Row 2: Big Editorial Amount on start + Terracotta Sparkline on end
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: AnimatedAmountText(
                  amount: state.monthlyExpenses,
                  blurred: state.privacyBlurEnabled,
                  style: GeebyTypography.serif(
                    size: 35,
                    weight: FontWeight.w700,
                    color: GeebyColors.ink(isDark),
                    letterSpacing: -0.8,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                width: 104,
                height: 36,
                child: LineChart(
                  LineChartData(
                    minY: 0,
                    gridData: const FlGridData(show: false),
                    titlesData: const FlTitlesData(show: false),
                    borderData: FlBorderData(show: false),
                    lineTouchData: const LineTouchData(enabled: false),
                    lineBarsData: [
                      LineChartBarData(
                        spots: state.monthlyExpenses > 0
                            ? spots
                            : const [FlSpot(0, 1), FlSpot(1, 1), FlSpot(2, 1)],
                        isCurved: true,
                        curveSmoothness: 0.3,
                        barWidth: 2.3,
                        color: terra,
                        dotData: FlDotData(
                          show: true,
                          checkToShowDot: (spot, barData) =>
                              spot == barData.spots.last,
                          getDotPainter: (_, _, _, _) => FlDotCirclePainter(
                            radius: 3.4,
                            color: terra,
                            strokeWidth: 0,
                          ),
                        ),
                        belowBarData: BarAreaData(show: false),
                      ),
                    ],
                  ),
                  duration: const Duration(milliseconds: 700),
                  curve: Curves.easeOutCubic,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Row 3: Crisp Terracotta Progress Bar
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: state.budgetProgress),
              duration: const Duration(milliseconds: 540),
              curve: Curves.easeOutCubic,
              builder: (context, v, _) => LinearProgressIndicator(
                value: v,
                minHeight: 6,
                backgroundColor: isDark
                    ? GeebyColors.darkElevated
                    : GeebyColors.lightBg,
                valueColor: AlwaysStoppedAnimation(terra),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                s.isEnglish
                    ? '${pctUsed.toStringAsFixed(1)}% used'
                    : 'استهلكت ${pctUsed.toStringAsFixed(1)}%',
                style: TextStyle(
                  color: GeebyColors.muted(isDark),
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Text(
                '${formatMoney(remaining, isEnglish: s.isEnglish)} ${s.remaining}',
                style: TextStyle(
                  color: GeebyColors.muted(isDark),
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(height: 0.8, color: GeebyColors.border(isDark)),
          const SizedBox(height: 14),

          // Row 4: Flat 3-column Cairo Paper summary with outline icons & hairline dividers
          IntrinsicHeight(
            child: Row(
              children: [
                _HeroStat(
                  icon: CupertinoIcons.arrow_down_left,
                  label: s.income,
                  amount: state.monthlyIncome,
                  blurred: state.privacyBlurEnabled,
                  color: GeebyColors.sage(isDark),
                  prefix: state.monthlyIncome > 0 ? '+' : '',
                  isFirst: true,
                ),
                VerticalDivider(
                  width: 1,
                  thickness: 1,
                  color: GeebyColors.border(isDark),
                ),
                _HeroStat(
                  icon: CupertinoIcons.arrow_right_arrow_left,
                  label: s.isEnglish ? 'Transfers' : 'تحويلات',
                  amount: state.monthlySelfTransfers,
                  blurred: state.privacyBlurEnabled,
                  color: GeebyColors.cobalt(isDark),
                ),
                VerticalDivider(
                  width: 1,
                  thickness: 1,
                  color: GeebyColors.border(isDark),
                ),
                _HeroStat(
                  icon: CupertinoIcons.checkmark_shield,
                  label: s.isEnglish ? 'Free' : 'حر للصرف',
                  amount: state.freeToSpendRemaining,
                  blurred: state.privacyBlurEnabled,
                  color: GeebyColors.ink(isDark),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroStat extends StatelessWidget {
  const _HeroStat({
    required this.icon,
    required this.label,
    required this.amount,
    required this.blurred,
    required this.color,
    this.prefix = '',
    this.isFirst = false,
  });

  final IconData icon;
  final String label;
  final double amount;
  final bool blurred;
  final Color color;
  final String prefix;
  final bool isFirst;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final rawNum = formatMoney(amount, isEnglish: true).replaceFirst('EGP ', '');

    return Expanded(
      child: Padding(
        padding: EdgeInsetsDirectional.only(
          start: isFirst ? 0 : 12,
          end: 6,
          top: 2,
          bottom: 2,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 13.5, color: color),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: GeebyColors.muted(isDark),
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            ImageFiltered(
              imageFilter: ImageFilter.blur(
                sigmaX: blurred ? 7 : 0,
                sigmaY: blurred ? 7 : 0,
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  '$prefix$rawNum',
                  maxLines: 1,
                  style: GeebyTypography.mono(
                    size: 15.5,
                    weight: FontWeight.w700,
                    color: color,
                  ),
                ),
              ),
            ),
          ],
        ),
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
      padding: const EdgeInsetsDirectional.only(end: 10),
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
          scale: _pressed ? 0.94 : 1,
          duration: const Duration(milliseconds: 120),
          child: Container(
            width: 82,
            height: 76,
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
            decoration: BoxDecoration(
              color: GeebyColors.card(isDark),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: GeebyColors.border(isDark), width: 1.0),
              boxShadow: [
                BoxShadow(
                  color: GeebyColors.emeraldDeep.withValues(
                    alpha: isDark ? 0.16 : 0.03,
                  ),
                  blurRadius: 4,
                  offset: const Offset(0, 1),
                ),
              ],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(widget.icon, size: 21, color: widget.color),
                const SizedBox(height: 6),
                Text(
                  widget.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: GeebyColors.ink(isDark),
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
    final titleSize = lerpDouble(24, 18, smoothT)!;
    final blurSigma = lerpDouble(0, 24, smoothT)!;

    final bgColor = GeebyColors.bg(isDark).withValues(alpha: 0.90 * smoothT);
    final borderColor = GeebyColors.border(isDark).withValues(alpha: smoothT);

    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
        child: Container(
          padding: EdgeInsets.fromLTRB(
            16,
            topInset + lerpDouble(10, 6, smoothT)!,
            16,
            lerpDouble(12, 8, smoothT)!,
          ),
          decoration: BoxDecoration(
            color: bgColor,
            border: Border(bottom: BorderSide(color: borderColor, width: 0.8)),
          ),
          child: Row(
            children: [
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: GeebyColors.border(isDark),
                    width: 1.0,
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(11),
                  child: Image.asset(
                    'assets/icon/geeby_icon.png',
                    width: lerpDouble(38, 32, smoothT)!,
                    height: lerpDouble(38, 32, smoothT)!,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              const SizedBox(width: 10),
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
                          height: lerpDouble(16, 0, smoothT),
                          child: Text(
                            greetingText,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w500,
                                  color: GeebyColors.muted(isDark),
                                ),
                          ),
                        ),
                      ),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          appName,
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(
                                fontSize: titleSize,
                                fontWeight: FontWeight.w800,
                              ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          appName == 'Geeby' ? 'جَيْبي' : 'Geeby',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: accent,
                          ),
                        ),
                        // Compact live monthly spend pill glides in when scrolled!
                        if (smoothT > 0.25) ...[
                          const SizedBox(width: 8),
                          Opacity(
                            opacity: ((smoothT - 0.25) / 0.75).clamp(0.0, 1.0),
                            child: Transform.translate(
                              offset: Offset(0, (1.0 - smoothT) * 8),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: GeebyColors.terraTint(isDark),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: AnimatedAmountText(
                                  amount: monthlyExpenses,
                                  blurred: privacyBlurred,
                                  style: TextStyle(
                                    fontSize: 11.5,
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
              GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  onToggleTheme();
                },
                child: Container(
                  width: lerpDouble(38, 34, smoothT)!,
                  height: lerpDouble(38, 34, smoothT)!,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: GeebyColors.terra(isDark),
                  ),
                  child: Icon(
                    isDark
                        ? CupertinoIcons.sun_max_fill
                        : CupertinoIcons.moon_stars_fill,
                    size: lerpDouble(17, 15.5, smoothT)!,
                    color: isDark ? GeebyColors.darkBg : Colors.white,
                  ),
                ),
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
