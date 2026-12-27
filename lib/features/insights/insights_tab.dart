import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../core/database/categories_catalog.dart';
import '../../core/l10n/geeby_strings.dart';
import '../../core/parser/parsed_transaction.dart';
import '../../core/theme/geeby_theme.dart';
import '../../core/widgets/calm_animated_widgets.dart';
import '../../core/widgets/geeby_animated_scenes.dart';
import '../../core/widgets/ios_selection_widgets.dart';
import '../../core/widgets/liquid_glass_widgets.dart';
import '../transactions/cubit/geeby_cubit.dart';
import '../transactions/cubit/geeby_state.dart';
import 'monthly_wrapped_sheet.dart';

class InsightsTab extends StatefulWidget {
  const InsightsTab({super.key});

  @override
  State<InsightsTab> createState() => _InsightsTabState();
}

class _InsightsTabState extends State<InsightsTab> {
  int _selectedCategoryIdx = -1;
  int _timeframe = 0; // 0 = 7 days, 1 = Cycle
  int _monthsBack = 0; // 0 = current cycle, 1..12 = previous months

  List<({String label, double amount, bool isToday})> _buildSeries(
    GeebyState state,
    GeebyStrings s,
    List<dynamic> cycleTxs,
  ) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    if (_timeframe == 0 && _monthsBack == 0) {
      final buckets = <DateTime, double>{
        for (var i = 6; i >= 0; i--) today.subtract(Duration(days: i)): 0.0,
      };
      for (final tx in state.transactions) {
        if (tx.status != 'confirmed' ||
            tx.direction != TransactionDirection.expense.index) {
          continue;
        }
        final key =
            DateTime(tx.timestamp.year, tx.timestamp.month, tx.timestamp.day);
        if (buckets.containsKey(key)) {
          buckets[key] = buckets[key]! + state.toEgp(tx.amount, tx.currency);
        }
      }
      return buckets.entries.map((e) {
        final isToday = e.key == today;
        final label =
            isToday ? s.today : DateFormat('E', s.localeTag).format(e.key);
        return (label: label, amount: e.value, isToday: isToday);
      }).toList();
    }

    // Selected Cycle grouped into 6 smooth buckets
    final start = state.cycleStartForOffset(_monthsBack);
    final end = _monthsBack == 0 ? today : state.cycleEndForOffset(_monthsBack);
    final totalDays = (end.difference(start).inDays + 1).clamp(1, 31);
    final bucketCount = math.min(6, math.max(4, totalDays));
    final step = (totalDays / bucketCount).ceil().clamp(1, 31);
    final results = <({String label, double amount, bool isToday})>[];

    for (var b = 0; b < bucketCount; b++) {
      final bStart = start.add(Duration(days: b * step));
      final bEnd = start.add(Duration(days: (b + 1) * step));
      var sum = 0.0;
      for (final tx in state.transactionsForCycleOffset(_monthsBack)) {
        if (tx.status == 'confirmed' &&
            tx.direction == TransactionDirection.expense.index &&
            !tx.timestamp.isBefore(bStart) &&
            tx.timestamp.isBefore(bEnd)) {
          sum += state.toEgp(tx.amount, tx.currency);
        }
      }
      results.add((
        label: '${bStart.day}/${bStart.month}',
        amount: sum,
        isToday: _monthsBack == 0 && b == bucketCount - 1,
      ));
    }
    return results;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? GeebyColors.mintGlow : GeebyColors.emeraldPrimary;
    final s = GeebyStrings.of(context);

    return BlocBuilder<GeebyCubit, GeebyState>(
      builder: (context, state) {
        final activeTxs = state.transactionsForCycleOffset(_monthsBack);
        final catTotals = <String, double>{};
        final merchantTotals = <String, double>{};
        final txCountByCat = <String, int>{};
        var total = 0.0;

        for (final t in activeTxs) {
          if (t.status == 'confirmed' &&
              t.direction == TransactionDirection.expense.index) {
            final egp = state.toEgp(t.amount, t.currency);
            total += egp;
            catTotals[t.categoryId] = (catTotals[t.categoryId] ?? 0.0) + egp;
            txCountByCat[t.categoryId] = (txCountByCat[t.categoryId] ?? 0) + 1;
            final m = t.merchantOrRecipient?.trim();
            if (m != null && m.isNotEmpty) {
              merchantTotals[m] = (merchantTotals[m] ?? 0.0) + egp;
            }
          }
        }

        final byCategory = catTotals.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value));
        final cycleStart = state.cycleStartForOffset(_monthsBack);
        final cycleEnd = state.cycleEndForOffset(_monthsBack);
        final daysElapsed = _monthsBack == 0
            ? (DateTime.now().difference(cycleStart).inDays + 1).clamp(1, 31)
            : cycleEnd.difference(cycleStart).inDays.clamp(1, 31);
        final dailyAvg = total / daysElapsed;
        final topCat = byCategory.isNotEmpty
            ? CategoriesCatalog.byId(byCategory.first.key)
            : null;
        final momPct = _monthsBack == 0 ? state.monthOverMonthChangePct : null;
        MapEntry<String, double>? topMerchant;
        if (merchantTotals.isNotEmpty) {
          final sortedM = merchantTotals.entries.toList()
            ..sort((a, b) => b.value.compareTo(a.value));
          topMerchant = sortedM.first;
        }

        final monthTitle = DateFormat('MMMM yyyy', s.localeTag).format(cycleStart);
        final series = _buildSeries(state, s, activeTxs);
        final seriesTotal = series.fold<double>(0.0, (acc, e) => acc + e.amount);
        final maxY = series.fold<double>(100.0, (m, e) => math.max(m, e.amount));

        final activeValid = _selectedCategoryIdx >= 0 &&
            _selectedCategoryIdx < byCategory.length;
        final activeEntry =
            activeValid ? byCategory[_selectedCategoryIdx] : null;
        final activeCat = activeEntry != null
            ? CategoriesCatalog.byId(activeEntry.key)
            : null;

        return ListView(
          padding: EdgeInsets.fromLTRB(
            20,
            MediaQuery.of(context).padding.top + 12,
            20,
            122,
          ),
          physics: const BouncingScrollPhysics(),
          children: [
            // ── Header + Wrapped Story CTA ──
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.smartInsights,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurface
                                  .withValues(alpha: 0.55),
                            ),
                      ),
                      Text(
                        s.insightsTitle,
                        style:
                            Theme.of(context).textTheme.headlineSmall?.copyWith(
                                  fontSize: 26,
                                  fontWeight: FontWeight.w800,
                                ),
                      ),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: () {
                    HapticFeedback.lightImpact();
                    showGeebyGlassSheet<void>(
                      context: context,
                      builder: (_) => BlocProvider.value(
                        value: context.read<GeebyCubit>(),
                        child: const MonthlyWrappedSheet(),
                      ),
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: isDark
                          ? GeebyColors.mintGlow
                          : GeebyColors.emeraldDeep,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      s.monthlyWrapped,
                      style: TextStyle(
                        color: isDark ? GeebyColors.emeraldDeep : Colors.white,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ).animate().fadeIn(duration: 300.ms).slideY(begin: -0.04),
            const SizedBox(height: 14),

            // ── Month History Switcher (< Month Year >) ──
            LiquidGlassCard(
              borderRadius: 18,
              blur: 18,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              child: Row(
                children: [
                  LiquidGlassCircleButton(
                    icon: s.backChevron,
                    size: 32,
                    iconSize: 14,
                    onTap: () {
                      if (_monthsBack < 12) {
                        HapticFeedback.selectionClick();
                        setState(() {
                          _monthsBack++;
                          _selectedCategoryIdx = -1;
                        });
                      }
                    },
                  ),
                  Expanded(
                    child: GestureDetector(
                      onTap: _monthsBack > 0
                          ? () {
                              HapticFeedback.selectionClick();
                              setState(() {
                                _monthsBack = 0;
                                _selectedCategoryIdx = -1;
                              });
                            }
                          : null,
                      child: Column(
                        children: [
                          Text(
                            monthTitle,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          if (_monthsBack > 0)
                            Text(
                              s.isEnglish
                                  ? 'Tap to return to current month'
                                  : 'اضغط للرجوع للشهر الحالي',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                color: accent,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  Opacity(
                    opacity: _monthsBack == 0 ? 0.30 : 1.0,
                    child: LiquidGlassCircleButton(
                      icon: s.forwardChevron,
                      size: 32,
                      iconSize: 14,
                      onTap: () {
                        if (_monthsBack > 0) {
                          HapticFeedback.selectionClick();
                          setState(() {
                            _monthsBack--;
                            _selectedCategoryIdx = -1;
                          });
                        }
                      },
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // ── Timeframe Sliding Segment (only for current month) ──
            if (_monthsBack == 0) ...[
              GeebySlidingSegment<int>(
                values: {
                  0: s.last7Days,
                  1: s.currentCycle,
                },
                selected: _timeframe,
                onChanged: (v) => setState(() => _timeframe = v),
              ),
              const SizedBox(height: 14),
            ],

            // ── Signature Card #1: Apple Stocks / Revolut Glowing Area Spline Chart ──
            LiquidGlassCard(
              borderRadius: 28,
              blur: 24,
              padding: const EdgeInsets.fromLTRB(18, 20, 18, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _monthsBack > 0
                                ? monthTitle
                                : (_timeframe == 0
                                    ? s.totalLast7Days
                                    : s.totalCurrentCycle),
                            style:
                                Theme.of(context).textTheme.bodySmall?.copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface
                                          .withValues(alpha: 0.58),
                                    ),
                          ),
                          const SizedBox(height: 3),
                          AnimatedAmountText(
                            amount: seriesTotal,
                            blurred: state.privacyBlurEnabled,
                            style: Theme.of(context)
                                .textTheme
                                .displaySmall!
                                .copyWith(fontSize: 27),
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: momPct != null && momPct > 0
                              ? (isDark
                                  ? GeebyColors.expenseDark
                                      .withValues(alpha: 0.16)
                                  : GeebyColors.expenseTint)
                              : (isDark
                                  ? const Color(0xFF003824)
                                  : GeebyColors.incomeTint),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          momPct == null
                              ? (s.isEnglish
                                  ? 'Avg ${formatMoney(dailyAvg, isEnglish: true)}/day'
                                  : 'متوسط ${formatMoney(dailyAvg)}/يوم')
                              : (momPct <= 0
                                  ? (s.isEnglish
                                      ? '↓ Saved ${momPct.abs().toStringAsFixed(0)}%'
                                      : '↓ وفّرت ${momPct.abs().toStringAsFixed(0)}%')
                                  : '↑ +${momPct.toStringAsFixed(0)}%'),
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: momPct != null && momPct > 0
                                ? (isDark
                                    ? GeebyColors.expenseDark
                                    : GeebyColors.expenseLight)
                                : (isDark
                                    ? GeebyColors.incomeDark
                                    : GeebyColors.incomeLight),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    height: 142,
                    child: LineChart(
                      LineChartData(
                        minY: 0,
                        maxY: maxY * 1.22,
                        gridData: FlGridData(
                          show: true,
                          drawVerticalLine: false,
                          horizontalInterval: (maxY / 2.5).clamp(1, 999999),
                          getDrawingHorizontalLine: (_) => FlLine(
                            color: Theme.of(context)
                                .colorScheme
                                .onSurface
                                .withValues(alpha: 0.06),
                            strokeWidth: 1,
                            dashArray: [4, 4],
                          ),
                        ),
                        borderData: FlBorderData(show: false),
                        lineTouchData: LineTouchData(
                          handleBuiltInTouches: true,
                          touchTooltipData: LineTouchTooltipData(
                            getTooltipColor: (_) => isDark
                                ? const Color(0xFF1F2438)
                                : const Color(0xFF11131C),
                            tooltipRoundedRadius: 12,
                            getTooltipItems: (spots) => spots
                                .map(
                                  (s) => LineTooltipItem(
                                    formatMoney(s.y),
                                    const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                )
                                .toList(),
                          ),
                        ),
                        titlesData: FlTitlesData(
                          topTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          leftTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          rightTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              interval: 1,
                              reservedSize: 26,
                              getTitlesWidget: (val, _) {
                                final idx = val.toInt();
                                if (idx < 0 || idx >= series.length) {
                                  return const SizedBox.shrink();
                                }
                                final item = series[idx];
                                return Padding(
                                  padding: const EdgeInsets.only(top: 8),
                                  child: Text(
                                    item.label,
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: item.isToday
                                          ? FontWeight.w800
                                          : FontWeight.w500,
                                      color: item.isToday
                                          ? accent
                                          : Theme.of(context)
                                              .colorScheme
                                              .onSurface
                                              .withValues(alpha: 0.50),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                        lineBarsData: [
                          LineChartBarData(
                            spots: List.generate(
                              series.length,
                              (i) => FlSpot(i.toDouble(), series[i].amount),
                            ),
                            isCurved: true,
                            curveSmoothness: 0.34,
                            preventCurveOverShooting: true,
                            barWidth: 2.8,
                            color: accent,
                            dotData: FlDotData(
                              show: true,
                              checkToShowDot: (spot, _) => spot.y > 0,
                              getDotPainter: (spot, _, _, _) =>
                                  FlDotCirclePainter(
                                radius: 4.0,
                                color: isDark
                                    ? Colors.white
                                    : GeebyColors.emeraldDeep,
                                strokeWidth: 2.5,
                                strokeColor: Colors.white,
                              ),
                            ),
                            belowBarData: BarAreaData(
                              show: true,
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  accent.withValues(alpha: 0.18),
                                  accent.withValues(alpha: 0.0),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      duration: const Duration(milliseconds: 650),
                      curve: Curves.easeOutCubic,
                    ),
                  ),
                ],
              ),
            ).animate().fadeIn(delay: 60.ms, duration: 380.ms).slideY(begin: 0.04),
            const SizedBox(height: 14),

            // ── Signature Card #2: Apple Health Rounded-Cap Segmented Ring + Storage Bar ──
            LiquidGlassCard(
              borderRadius: 28,
              blur: 24,
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        s.spendingDistribution,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                      if (activeValid)
                        GestureDetector(
                          onTap: () =>
                              setState(() => _selectedCategoryIdx = -1),
                          child: Text(
                            s.showTotal,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: accent,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  if (byCategory.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      child: Column(
                        children: [
                          const GeebyAnimatedScene(
                            kind: GeebySceneKind.chartWave,
                            size: 98,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            s.noConfirmedExpenses,
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurface
                                      .withValues(alpha: 0.52),
                                ),
                          ),
                        ],
                      ),
                    )
                  else ...[
                    // Slim Apple-Style Rounded-Cap Radial Ring
                    SizedBox(
                      width: 214,
                      height: 214,
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: 1),
                        duration: const Duration(milliseconds: 900),
                        curve: Curves.easeOutCubic,
                        builder: (context, animVal, _) {
                          return CustomPaint(
                            painter: _RoundedSegmentRingPainter(
                              segments: [
                                for (var i = 0; i < byCategory.length; i++)
                                  _RingSegment(
                                    fraction: total > 0
                                        ? byCategory[i].value / total
                                        : 0,
                                    color: CategoriesCatalog.byId(
                                      byCategory[i].key,
                                    ).color,
                                    highlighted: i == _selectedCategoryIdx,
                                  ),
                              ],
                              progress: animVal,
                              trackColor: Theme.of(context)
                                  .colorScheme
                                  .onSurface
                                  .withValues(alpha: 0.06),
                            ),
                            child: Center(
                              child: Container(
                                width: 142,
                                height: 142,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: isDark
                                      ? Colors.white.withValues(alpha: 0.04)
                                      : Colors.black.withValues(alpha: 0.025),
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Container(
                                      width: 34,
                                      height: 34,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: (activeCat?.color ?? accent)
                                            .withValues(alpha: 0.16),
                                      ),
                                      child: Icon(
                                        activeCat?.icon ??
                                            CupertinoIcons.chart_pie_fill,
                                        size: 16,
                                        color: activeCat?.color ?? accent,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      activeCat?.label(s.isEnglish) ??
                                          s.monthTotal,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w600,
                                            color: activeCat?.color ??
                                                Theme.of(context)
                                                    .colorScheme
                                                    .onSurface
                                                    .withValues(alpha: 0.58),
                                          ),
                                    ),
                                    const SizedBox(height: 2),
                                    AnimatedAmountText(
                                      amount: activeEntry?.value ?? total,
                                      blurred: state.privacyBlurEnabled,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium!
                                          .copyWith(
                                            fontSize: 17,
                                            fontWeight: FontWeight.w800,
                                          ),
                                    ),
                                    if (activeEntry != null && total > 0)
                                      Text(
                                        '${((activeEntry.value / total) * 100).toStringAsFixed(0)}%',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w800,
                                          color: activeCat?.color,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Apple iPhone Storage-style Horizontal Segmented Bar
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: SizedBox(
                        height: 10,
                        child: Row(
                          children: List.generate(byCategory.length, (i) {
                            final cat = CategoriesCatalog.byId(byCategory[i].key);
                            final flex =
                                ((byCategory[i].value / total) * 1000)
                                    .round()
                                    .clamp(1, 1000);
                            return Expanded(
                              flex: flex,
                              child: Container(
                                margin: EdgeInsetsDirectional.only(
                                  end: i < byCategory.length - 1 ? 3 : 0,
                                ),
                                decoration: BoxDecoration(
                                  color: cat.color,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                              ),
                            );
                          }),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Interactive Category Legend Pills
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      alignment: WrapAlignment.center,
                      children: List.generate(byCategory.length, (i) {
                        final cat = CategoriesCatalog.byId(byCategory[i].key);
                        final selected = _selectedCategoryIdx == i;
                        final pct = total > 0
                            ? ((byCategory[i].value / total) * 100)
                                .toStringAsFixed(0)
                            : '0';
                        return GestureDetector(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setState(
                              () => _selectedCategoryIdx = selected ? -1 : i,
                            );
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 11,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: selected
                                  ? cat.color.withValues(alpha: 0.22)
                                  : cat.color.withValues(alpha: 0.09),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: selected
                                    ? cat.color
                                    : cat.color.withValues(alpha: 0.22),
                                width: 0.9,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 7,
                                  height: 7,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: cat.color,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  '${cat.label(s.isEnglish)} $pct%',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: selected
                                        ? FontWeight.w700
                                        : FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }),
                    ),
                  ],
                ],
              ),
            ).animate().fadeIn(delay: 120.ms, duration: 400.ms).slideY(begin: 0.04),
            const SizedBox(height: 14),

            // ── Compact Bento Highlights Row ──
            Row(
              children: [
                Expanded(
                  child: _MiniKpiCard(
                    icon: topCat?.icon ?? CupertinoIcons.tag_fill,
                    color: topCat?.color ?? GeebyColors.sandGold,
                    label: s.topCategory,
                    value: topCat?.label(s.isEnglish) ?? '—',
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _MiniKpiCard(
                    icon: CupertinoIcons.bag_fill,
                    color: GeebyColors.sandGold,
                    label: s.topMerchant,
                    value: topMerchant?.key ?? '—',
                  ),
                ),
              ],
            ).animate().fadeIn(delay: 160.ms),

            if (byCategory.isNotEmpty) ...[
              const SizedBox(height: 18),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  s.categoryDetails,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
              ),
              const SizedBox(height: 10),
              ...List.generate(byCategory.length, (i) {
                final entry = byCategory[i];
                final cat = CategoriesCatalog.byId(entry.key);
                final share = total > 0 ? (entry.value / total) : 0.0;
                final count = txCountByCat[entry.key] ?? 1;

                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: GestureDetector(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(
                        () => _selectedCategoryIdx =
                            _selectedCategoryIdx == i ? -1 : i,
                      );
                    },
                    child: LiquidGlassCard(
                      borderRadius: 20,
                      padding: const EdgeInsets.all(15),
                      borderColor: _selectedCategoryIdx == i
                          ? cat.color.withValues(alpha: 0.65)
                          : null,
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: cat.color.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child:
                                    Icon(cat.icon, size: 19, color: cat.color),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      cat.label(s.isEnglish),
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium,
                                    ),
                                    Text(
                                      '$count عمليات • ${(share * 100).toStringAsFixed(0)}%',
                                      style:
                                          Theme.of(context).textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                              AnimatedAmountText(
                                amount: entry.value,
                                blurred: state.privacyBlurEnabled,
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium!
                                    .copyWith(fontWeight: FontWeight.w800),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(99),
                            child: TweenAnimationBuilder<double>(
                              tween: Tween(begin: 0, end: share),
                              duration: const Duration(milliseconds: 650),
                              curve: Curves.easeOutCubic,
                              builder: (_, animatedShare, _) =>
                                  LinearProgressIndicator(
                                value: animatedShare,
                                minHeight: 6,
                                backgroundColor:
                                    cat.color.withValues(alpha: 0.14),
                                valueColor: AlwaysStoppedAnimation(cat.color),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ],
          ],
        );
      },
    );
  }
}

class _RingSegment {
  const _RingSegment({
    required this.fraction,
    required this.color,
    required this.highlighted,
  });

  final double fraction;
  final Color color;
  final bool highlighted;
}

/// Custom Apple Health / Revolut-style slim rounded-cap segmented radial ring.
class _RoundedSegmentRingPainter extends CustomPainter {
  _RoundedSegmentRingPainter({
    required this.segments,
    required this.progress,
    required this.trackColor,
  });

  final List<_RingSegment> segments;
  final double progress;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width / 2) - 14;
    final rect = Rect.fromCircle(center: center, radius: radius);

    // Subtle background ring track
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = trackColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 15,
    );

    if (segments.isEmpty) return;

    final gapAngle = segments.length > 1 ? 0.13 : 0.0;
    final totalAvailable = (math.pi * 2) - (gapAngle * segments.length);
    var startAngle = -math.pi / 2;

    for (final seg in segments) {
      final sweep = (totalAvailable * seg.fraction * progress).clamp(0.0, math.pi * 2);
      if (sweep > 0.01) {
        final strokeW = seg.highlighted ? 19.0 : 15.0;

        // Soft glowing halo behind highlighted segment
        if (seg.highlighted) {
          canvas.drawArc(
            rect,
            startAngle,
            sweep,
            false,
            Paint()
              ..color = seg.color.withValues(alpha: 0.35)
              ..style = PaintingStyle.stroke
              ..strokeWidth = strokeW + 6
              ..strokeCap = StrokeCap.round
              ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
          );
        }

        canvas.drawArc(
          rect,
          startAngle,
          sweep,
          false,
          Paint()
            ..color = seg.color
            ..style = PaintingStyle.stroke
            ..strokeWidth = strokeW
            ..strokeCap = StrokeCap.round,
        );
      }
      startAngle += (totalAvailable * seg.fraction) + gapAngle;
    }
  }

  @override
  bool shouldRepaint(covariant _RoundedSegmentRingPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.segments != segments;
}

class _MiniKpiCard extends StatelessWidget {
  const _MiniKpiCard({
    required this.icon,
    required this.color,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final Color color;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return LiquidGlassCard(
      borderRadius: 20,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, size: 17, color: color),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: 11.5,
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withValues(alpha: 0.55),
                      ),
                ),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
