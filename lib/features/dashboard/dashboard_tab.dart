import 'dart:ui';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:geeby/core/data/database/geeby_database.dart';
import 'package:geeby/core/l10n/geeby_strings.dart';
import 'package:geeby/core/services/parser/parsed_transaction.dart';
import 'package:geeby/core/theme/geeby_theme.dart';
import 'package:geeby/core/widgets/calm_animated_widgets.dart';
import 'package:geeby/core/widgets/geeby_animated_scenes.dart';
import 'package:geeby/core/widgets/ios_selection_widgets.dart';
import 'package:geeby/core/widgets/liquid_glass_widgets.dart';
import 'package:geeby/features/planning/budgets/category_budgets_screen.dart';
import 'package:geeby/features/planning/commitments/commitments_screen.dart';
import 'package:geeby/features/planning/debts/debts_split_screen.dart';
import 'package:geeby/features/planning/rules/smart_rules_screen.dart';
import 'package:geeby/features/planning/savings/savings_goals_screen.dart';
import 'package:geeby/features/settings/security/security_backup_screen.dart';
import 'package:geeby/features/planning/tags/trips_tags_screen.dart';
import 'package:geeby/app/cubit/geeby_cubit.dart';
import 'package:geeby/app/cubit/geeby_state.dart';
import 'package:geeby/features/transactions/transaction_detail_sheet.dart';

part 'widgets/dashboard_hero_card.dart';
part 'widgets/dashboard_chrome.dart';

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
                            final exhaustedToday =
                                state.isTodayAllowanceExhausted;
                            final accent = exhaustedToday
                                ? GeebyColors.amber(isDark)
                                : GeebyColors.sage(isDark);
                            final tintBg = exhaustedToday
                                ? GeebyColors.amberTint(isDark)
                                : GeebyColors.sageTint(isDark);
                            final tomorrowStr = state.privacyBlurEnabled
                                ? '••••'
                                : formatMoney(
                                    state.tomorrowDailyAllowance,
                                    isEnglish: s.isEnglish,
                                  );

                            return AnimatedContainer(
                              duration: const Duration(milliseconds: 240),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 16,
                              ),
                              decoration: BoxDecoration(
                                color: tintBg,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: accent.withValues(alpha: 0.26),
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
                                            color: accent,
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
                                        if (exhaustedToday) ...[
                                          const SizedBox(height: 4),
                                          Text(
                                            s.isEnglish
                                                ? 'Today\'s share used • Tomorrow $tomorrowStr/day'
                                                : 'خلصت حصة النهارده • من بكرة متاح $tomorrowStr/يوم',
                                            style: TextStyle(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w600,
                                              color: accent,
                                            ),
                                          ),
                                        ],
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
                                        color: accent.withValues(alpha: 0.28),
                                        width: 1.0,
                                      ),
                                    ),
                                    child: Text(
                                      '${state.daysRemainingInCycle} ${s.daysLeft}',
                                      style: GeebyTypography.mono(
                                        size: 11.5,
                                        weight: FontWeight.w600,
                                        color: accent,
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

