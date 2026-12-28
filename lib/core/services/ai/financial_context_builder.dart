import 'package:intl/intl.dart';

import 'package:geeby/app/cubit/geeby_state.dart';
import 'package:geeby/core/constants/categories_catalog.dart';

class CategoryMetric {
  const CategoryMetric({
    required this.categoryId,
    required this.nameAr,
    required this.nameEn,
    required this.amountEgp,
    required this.sharePct,
  });

  final String categoryId;
  final String nameAr;
  final String nameEn;
  final double amountEgp;
  final double sharePct;

  Map<String, dynamic> toJson() => {
        'categoryId': categoryId,
        'nameAr': nameAr,
        'nameEn': nameEn,
        'amountEgp': double.parse(amountEgp.toStringAsFixed(2)),
        'sharePct': double.parse(sharePct.toStringAsFixed(1)),
      };
}

class UpcomingItemMetric {
  const UpcomingItemMetric({
    required this.title,
    required this.kind,
    required this.amountEgp,
    this.dueDay,
    this.progressPct,
  });

  final String title;
  final String kind; // 'bill' | 'installment' | 'subscription' | 'gam3eya' | 'goal'
  final double amountEgp;
  final int? dueDay;
  final double? progressPct;

  Map<String, dynamic> toJson() => {
        'title': title,
        'kind': kind,
        'amountEgp': double.parse(amountEgp.toStringAsFixed(2)),
        if (dueDay != null) 'dueDay': dueDay,
        if (progressPct != null)
          'progressPct': double.parse(progressPct!.toStringAsFixed(1)),
      };
}

/// Strictly grounded local financial snapshot (zero raw SMS, zero LLM math).
class FinancialContextSnapshot {
  const FinancialContextSnapshot({
    required this.cycleStartIso,
    required this.cycleEndIso,
    required this.monthlyBudgetEgp,
    required this.actualExpensesEgp,
    required this.remainingBudgetEgp,
    required this.safeToSpendTodayEgp,
    required this.dailyAllowanceEgp,
    required this.todayExpensesEgp,
    required this.daysRemaining,
    required this.incomeEgp,
    required this.selfTransfersEgp,
    required this.freeToSpendEgp,
    required this.previousCycleExpensesEgp,
    required this.periodDeltaPct,
    required this.needsReviewCount,
    required this.topCategories,
    required this.upcomingCommitments,
    required this.activeSavingsCircles,
    required this.privacyHidden,
  });

  final String cycleStartIso;
  final String cycleEndIso;
  final double monthlyBudgetEgp;
  final double actualExpensesEgp;
  final double remainingBudgetEgp;
  final double safeToSpendTodayEgp;
  final double dailyAllowanceEgp;
  final double todayExpensesEgp;
  final int daysRemaining;
  final double incomeEgp;
  final double selfTransfersEgp;
  final double freeToSpendEgp;
  final double previousCycleExpensesEgp;
  final double? periodDeltaPct;
  final int needsReviewCount;
  final List<CategoryMetric> topCategories;
  final List<UpcomingItemMetric> upcomingCommitments;
  final List<UpcomingItemMetric> activeSavingsCircles;
  final bool privacyHidden;

  Map<String, dynamic> toStructuredJson() => {
        'cycle': {
          'start': cycleStartIso,
          'end': cycleEndIso,
          'daysRemaining': daysRemaining,
        },
        'budget': {
          'monthlyBudgetEgp': _r(monthlyBudgetEgp),
          'actualExpensesEgp': _r(actualExpensesEgp),
          'remainingBudgetEgp': _r(remainingBudgetEgp),
          'freeToSpendEgp': _r(freeToSpendEgp),
          'safeToSpendTodayEgp': _r(safeToSpendTodayEgp),
          'dailyAllowanceEgp': _r(dailyAllowanceEgp),
          'todayExpensesEgp': _r(todayExpensesEgp),
        },
        'cashflow': {
          'incomeEgp': _r(incomeEgp),
          'selfTransfersExcludedEgp': _r(selfTransfersEgp),
        },
        'comparison': {
          'previousCycleExpensesEgp': _r(previousCycleExpensesEgp),
          'deltaPct': periodDeltaPct != null ? _r(periodDeltaPct!) : null,
        },
        'needsReviewCount': needsReviewCount,
        'topCategories': topCategories.map((c) => c.toJson()).toList(),
        'upcomingCommitments':
            upcomingCommitments.map((u) => u.toJson()).toList(),
        'activeSavingsCircles':
            activeSavingsCircles.map((s) => s.toJson()).toList(),
      };

  static double _r(double v) => double.parse(v.toStringAsFixed(2));
}

/// Computes exact, deterministic financial metrics from local [GeebyState]
/// so any AI / narrative layer only explains verified numbers and never does math.
class FinancialContextBuilder {
  FinancialContextBuilder._();

  static FinancialContextSnapshot build(GeebyState state) {
    final dateFmt = DateFormat('yyyy-MM-dd');
    final expenses = state.monthlyExpenses;
    final remaining =
        (state.monthlyBudget - expenses).clamp(0.0, 99999999.0);

    final sortedCats = state.expenseByCategory.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final topCategories = sortedCats.take(6).map((e) {
      final cat = CategoriesCatalog.byId(e.key);
      final pct = expenses > 0 ? (e.value / expenses) * 100.0 : 0.0;
      return CategoryMetric(
        categoryId: e.key,
        nameAr: cat.nameAr,
        nameEn: cat.nameEn,
        amountEgp: e.value,
        sharePct: pct,
      );
    }).toList();

    final upcoming = state.recurringItems
        .where((r) => !r.paidThisCycle)
        .map(
          (r) => UpcomingItemMetric(
            title: r.title,
            kind: r.kind,
            amountEgp: r.amount,
            dueDay: r.dueDay,
          ),
        )
        .toList()
      ..sort((a, b) => (a.dueDay ?? 31).compareTo(b.dueDay ?? 31));

    final circles = state.savingsGoals.map((g) {
      final pct = g.targetAmount > 0
          ? (g.savedAmount / g.targetAmount * 100).clamp(0.0, 100.0)
          : 0.0;
      return UpcomingItemMetric(
        title: g.title,
        kind: g.kind,
        amountEgp: (g.targetAmount - g.savedAmount).clamp(0.0, g.targetAmount),
        progressPct: pct,
      );
    }).toList();

    return FinancialContextSnapshot(
      cycleStartIso: dateFmt.format(state.currentCycleStart),
      cycleEndIso: dateFmt.format(state.cycleEndForOffset(0)),
      monthlyBudgetEgp: state.monthlyBudget,
      actualExpensesEgp: expenses,
      remainingBudgetEgp: remaining,
      safeToSpendTodayEgp: state.safeToSpendToday,
      dailyAllowanceEgp: state.dailySafeAllowance,
      todayExpensesEgp: state.todayExpensesEgp,
      daysRemaining: state.daysRemainingInCycle,
      incomeEgp: state.monthlyIncome,
      selfTransfersEgp: state.monthlySelfTransfers,
      freeToSpendEgp: state.freeToSpendRemaining,
      previousCycleExpensesEgp: state.previousCycleExpenses,
      periodDeltaPct: state.monthOverMonthChangePct,
      needsReviewCount: state.needsReviewTransactions.length,
      topCategories: topCategories,
      upcomingCommitments: upcoming,
      activeSavingsCircles: circles,
      privacyHidden: state.privacyBlurEnabled,
    );
  }
}
