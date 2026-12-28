import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';

import 'package:geeby/core/data/database/geeby_database.dart';
import 'package:geeby/core/services/parser/parsed_transaction.dart';
import 'package:geeby/core/theme/geeby_theme.dart';

class GeebyState extends Equatable {
  const GeebyState({
    this.transactions = const [],
    this.userAccounts = const [],
    this.merchantRules = const [],
    this.budgets = const [],
    this.recurringItems = const [],
    this.debtItems = const [],
    this.savingsGoals = const [],
    this.billingCycleStartDay = 1,
    this.monthlyBudget = 15000.0,
    this.privacyBlurEnabled = false,
    this.biometricLockEnabled = false,
    this.isAppLocked = false,
    this.themeMode = ThemeMode.light,
    this.fontFamily = GeebyFont.system,
    this.localeCode = 'ar',
    this.fxRates = defaultFxRates,
    this.notificationAccessGranted = false,
    this.batteryOptimizationIgnored = true,
    this.onboardingCompleted = false,
    this.clipboardSuggestion,
    this.lastStatusMessage,
    this.isLoading = true,
  });

  final List<Transaction> transactions;
  final List<UserAccount> userAccounts;
  final List<MerchantRule> merchantRules;
  final List<CategoryBudget> budgets;
  final List<RecurringItem> recurringItems;
  final List<DebtItem> debtItems;
  final List<SavingsGoal> savingsGoals;
  final int billingCycleStartDay;
  final double monthlyBudget;
  final bool privacyBlurEnabled;
  final bool biometricLockEnabled;
  final bool isAppLocked;
  static const Map<String, double> defaultFxRates = {
    'EGP': 1.0,
    'USD': 50.0,
    'EUR': 54.0,
    'SAR': 13.3,
    'AED': 13.6,
    'GBP': 63.0,
  };

  final ThemeMode themeMode;
  final GeebyFont fontFamily;
  final String localeCode;
  final Map<String, double> fxRates;
  final bool notificationAccessGranted;
  final bool batteryOptimizationIgnored;
  final bool onboardingCompleted;
  final ParsedTransaction? clipboardSuggestion;
  final String? lastStatusMessage;
  final bool isLoading;

  DateTime get currentCycleStart {
    final now = DateTime.now();
    if (now.day >= billingCycleStartDay) {
      return DateTime(now.year, now.month, billingCycleStartDay);
    }
    final prevMonth = DateTime(now.year, now.month - 1, 1);
    final maxDay = DateTime(prevMonth.year, prevMonth.month + 1, 0).day;
    final day = billingCycleStartDay.clamp(1, maxDay);
    return DateTime(prevMonth.year, prevMonth.month, day);
  }

  DateTime get previousCycleStart {
    final curr = currentCycleStart;
    final prevMonth = DateTime(curr.year, curr.month - 1, 1);
    final maxDay = DateTime(prevMonth.year, prevMonth.month + 1, 0).day;
    return DateTime(
      prevMonth.year,
      prevMonth.month,
      billingCycleStartDay.clamp(1, maxDay),
    );
  }

  List<Transaction> get cycleTransactions {
    final start = currentCycleStart;
    return transactions.where((t) => !t.timestamp.isBefore(start)).toList();
  }

  List<Transaction> get previousCycleTransactions {
    final start = previousCycleStart;
    final end = currentCycleStart;
    return transactions
        .where(
          (t) => !t.timestamp.isBefore(start) && t.timestamp.isBefore(end),
        )
        .toList();
  }

  DateTime cycleStartForOffset(int monthsBack) {
    final base = currentCycleStart;
    if (monthsBack <= 0) return base;
    final targetMonth = DateTime(base.year, base.month - monthsBack, 1);
    final maxDay = DateTime(targetMonth.year, targetMonth.month + 1, 0).day;
    return DateTime(
      targetMonth.year,
      targetMonth.month,
      billingCycleStartDay.clamp(1, maxDay),
    );
  }

  DateTime cycleEndForOffset(int monthsBack) {
    if (monthsBack <= 0) return nextCycleStart;
    return cycleStartForOffset(monthsBack - 1);
  }

  List<Transaction> transactionsForCycleOffset(int monthsBack) {
    if (monthsBack <= 0) return cycleTransactions;
    final start = cycleStartForOffset(monthsBack);
    final end = cycleEndForOffset(monthsBack);
    return transactions
        .where((t) => !t.timestamp.isBefore(start) && t.timestamp.isBefore(end))
        .toList();
  }

  List<Transaction> get needsReviewTransactions {
    return transactions.where((t) => t.status == 'needs_review').toList();
  }

  double toEgp(double amount, String currency) {
    final code = currency.toUpperCase().trim();
    final rate = fxRates[code] ?? defaultFxRates[code] ?? 1.0;
    return amount * rate;
  }

  DateTime get nextCycleStart {
    final curr = currentCycleStart;
    final nextMonth = DateTime(curr.year, curr.month + 1, 1);
    final maxDay = DateTime(nextMonth.year, nextMonth.month + 1, 0).day;
    return DateTime(
      nextMonth.year,
      nextMonth.month,
      billingCycleStartDay.clamp(1, maxDay),
    );
  }

  int get daysRemainingInCycle {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final diff = nextCycleStart.difference(today).inDays;
    return diff.clamp(1, 31);
  }

  static const Set<String> fixedMonthlyCategoryIds = {
    'subscriptions',
    'installments',
    'bills',
  };

  double get todayExpensesEgp {
    final now = DateTime.now();
    return cycleTransactions
        .where((t) =>
            t.status == 'confirmed' &&
            t.direction == TransactionDirection.expense.index &&
            t.timestamp.year == now.year &&
            t.timestamp.month == now.month &&
            t.timestamp.day == now.day)
        .fold(0.0, (sum, t) => sum + toEgp(t.amount, t.currency));
  }

  /// Today's daily-pocket expenses, excluding monthly fixed obligations
  /// (subscriptions, installments, bills) so paying a monthly bill today
  /// rebalances the remaining cycle instead of zeroing out today's pocket money.
  double get todayVariableExpensesEgp {
    final now = DateTime.now();
    return cycleTransactions
        .where((t) =>
            t.status == 'confirmed' &&
            t.direction == TransactionDirection.expense.index &&
            !fixedMonthlyCategoryIds.contains(t.categoryId) &&
            t.timestamp.year == now.year &&
            t.timestamp.month == now.month &&
            t.timestamp.day == now.day)
        .fold(0.0, (sum, t) => sum + toEgp(t.amount, t.currency));
  }

  double get dailySafeAllowance {
    final poolAtStartOfToday = freeToSpendRemaining + todayVariableExpensesEgp;
    return (poolAtStartOfToday / daysRemainingInCycle).clamp(0.0, 9999999.0);
  }

  double get safeToSpendToday =>
      (dailySafeAllowance - todayVariableExpensesEgp).clamp(0.0, 9999999.0);

  bool get isTodayAllowanceExhausted =>
      safeToSpendToday <= 0.01 && freeToSpendRemaining > 0.5;

  double get tomorrowDailyAllowance {
    final futureDays = (daysRemainingInCycle - 1).clamp(1, 31);
    return (freeToSpendRemaining / futureDays).clamp(0.0, 9999999.0);
  }

  double get monthlyExpenses {
    return cycleTransactions
        .where((t) =>
            t.status == 'confirmed' &&
            t.direction == TransactionDirection.expense.index)
        .fold(0.0, (sum, t) => sum + toEgp(t.amount, t.currency));
  }

  double get previousCycleExpenses {
    return previousCycleTransactions
        .where((t) =>
            t.status == 'confirmed' &&
            t.direction == TransactionDirection.expense.index)
        .fold(0.0, (sum, t) => sum + toEgp(t.amount, t.currency));
  }

  /// Positive means spending increased vs last month; negative means saved!
  double? get monthOverMonthChangePct {
    final prev = previousCycleExpenses;
    if (prev <= 0) return null;
    return ((monthlyExpenses - prev) / prev) * 100.0;
  }

  double get monthlyIncome {
    return cycleTransactions
        .where((t) =>
            t.status == 'confirmed' &&
            t.direction == TransactionDirection.income.index)
        .fold(0.0, (sum, t) => sum + toEgp(t.amount, t.currency));
  }

  double get monthlySelfTransfers {
    return cycleTransactions
        .where((t) =>
            t.status == 'confirmed' &&
            t.direction == TransactionDirection.selfTransfer.index)
        .fold(0.0, (sum, t) => sum + toEgp(t.amount, t.currency));
  }

  Map<String, double> get expenseByCategory {
    final map = <String, double>{};
    for (final t in cycleTransactions) {
      if (t.status == 'confirmed' &&
          t.direction == TransactionDirection.expense.index) {
        map[t.categoryId] =
            (map[t.categoryId] ?? 0.0) + toEgp(t.amount, t.currency);
      }
    }
    return map;
  }

  MapEntry<String, double>? get topMerchant {
    final map = <String, double>{};
    for (final t in cycleTransactions) {
      if (t.status == 'confirmed' &&
          t.direction == TransactionDirection.expense.index) {
        final name = t.merchantOrRecipient?.trim();
        if (name != null && name.isNotEmpty) {
          map[name] = (map[name] ?? 0.0) + toEgp(t.amount, t.currency);
        }
      }
    }
    if (map.isEmpty) return null;
    final sorted = map.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return sorted.first;
  }

  /// Extracts #tags from transaction notes for Trips & Events tracking.
  Map<String, List<Transaction>> get transactionsByTag {
    final regex = RegExp(r'#([^\s#]+)');
    final map = <String, List<Transaction>>{};
    for (final t in transactions) {
      final note = t.note ?? '';
      for (final match in regex.allMatches(note)) {
        final tag = '#${match.group(1)!}';
        map.putIfAbsent(tag, () => []).add(t);
      }
    }
    return map;
  }

  double get budgetProgress =>
      monthlyBudget > 0 ? (monthlyExpenses / monthlyBudget).clamp(0.0, 1.0) : 0;

  // Commitments stats
  double get totalMonthlyCommitments =>
      recurringItems.fold(0.0, (sum, r) => sum + r.amount);

  double get unpaidCommitmentsTotal => recurringItems
      .where((r) => !r.paidThisCycle)
      .fold(0.0, (sum, r) => sum + r.amount);

  double get freeToSpendRemaining =>
      (monthlyBudget - monthlyExpenses - unpaidCommitmentsTotal)
          .clamp(0.0, 9999999.0);

  // Debts / Split stats
  double get totalOwedToMe => debtItems
      .where((d) => !d.isSettled && d.isOwedToMe)
      .fold(0.0, (sum, d) => sum + d.amount);

  double get totalIOwe => debtItems
      .where((d) => !d.isSettled && !d.isOwedToMe)
      .fold(0.0, (sum, d) => sum + d.amount);

  // Savings goals stats
  double get totalSavedInGoals =>
      savingsGoals.fold(0.0, (sum, g) => sum + g.savedAmount);

  GeebyState copyWith({
    List<Transaction>? transactions,
    List<UserAccount>? userAccounts,
    List<MerchantRule>? merchantRules,
    List<CategoryBudget>? budgets,
    List<RecurringItem>? recurringItems,
    List<DebtItem>? debtItems,
    List<SavingsGoal>? savingsGoals,
    int? billingCycleStartDay,
    double? monthlyBudget,
    bool? privacyBlurEnabled,
    bool? biometricLockEnabled,
    bool? isAppLocked,
    ThemeMode? themeMode,
    GeebyFont? fontFamily,
    String? localeCode,
    Map<String, double>? fxRates,
    bool? notificationAccessGranted,
    bool? batteryOptimizationIgnored,
    bool? onboardingCompleted,
    ParsedTransaction? clipboardSuggestion,
    bool clearClipboardSuggestion = false,
    String? lastStatusMessage,
    bool clearStatusMessage = false,
    bool? isLoading,
  }) {
    return GeebyState(
      transactions: transactions ?? this.transactions,
      userAccounts: userAccounts ?? this.userAccounts,
      merchantRules: merchantRules ?? this.merchantRules,
      budgets: budgets ?? this.budgets,
      recurringItems: recurringItems ?? this.recurringItems,
      debtItems: debtItems ?? this.debtItems,
      savingsGoals: savingsGoals ?? this.savingsGoals,
      billingCycleStartDay: billingCycleStartDay ?? this.billingCycleStartDay,
      monthlyBudget: monthlyBudget ?? this.monthlyBudget,
      privacyBlurEnabled: privacyBlurEnabled ?? this.privacyBlurEnabled,
      biometricLockEnabled: biometricLockEnabled ?? this.biometricLockEnabled,
      isAppLocked: isAppLocked ?? this.isAppLocked,
      themeMode: themeMode ?? this.themeMode,
      fontFamily: fontFamily ?? this.fontFamily,
      localeCode: localeCode ?? this.localeCode,
      fxRates: fxRates ?? this.fxRates,
      notificationAccessGranted:
          notificationAccessGranted ?? this.notificationAccessGranted,
      batteryOptimizationIgnored:
          batteryOptimizationIgnored ?? this.batteryOptimizationIgnored,
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
      clipboardSuggestion: clearClipboardSuggestion
          ? null
          : (clipboardSuggestion ?? this.clipboardSuggestion),
      lastStatusMessage: clearStatusMessage
          ? null
          : (lastStatusMessage ?? this.lastStatusMessage),
      isLoading: isLoading ?? this.isLoading,
    );
  }

  @override
  List<Object?> get props => [
        transactions,
        userAccounts,
        merchantRules,
        budgets,
        recurringItems,
        debtItems,
        savingsGoals,
        billingCycleStartDay,
        monthlyBudget,
        privacyBlurEnabled,
        biometricLockEnabled,
        isAppLocked,
        themeMode,
        fontFamily,
        localeCode,
        fxRates,
        notificationAccessGranted,
        batteryOptimizationIgnored,
        onboardingCompleted,
        clipboardSuggestion,
        lastStatusMessage,
        isLoading,
      ];
}
