import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:local_auth/local_auth.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:geeby/core/constants/categories_catalog.dart';
import 'package:geeby/core/data/database/geeby_database.dart';
import 'package:geeby/core/services/deduplication/transaction_deduplicator.dart';
import 'package:geeby/core/services/io/geeby_spreadsheet_service.dart';
import 'package:geeby/core/services/notifications/geeby_notification_service.dart';
import 'package:geeby/core/services/parser/egypt_transaction_parser.dart';
import 'package:geeby/core/services/parser/parsed_transaction.dart';
import 'package:geeby/core/services/platform/ingestion_bridge.dart';
import 'package:geeby/core/services/platform/widget_sync_service.dart';
import 'package:geeby/core/theme/geeby_theme.dart';
import 'package:geeby/app/cubit/geeby_state.dart';

part 'parts/geeby_cubit_transactions.dart';
part 'parts/geeby_cubit_planning.dart';
part 'parts/geeby_cubit_io_security.dart';

class GeebyCubit extends Cubit<GeebyState> {
  GeebyCubit({
    required GeebyDatabase database,
    required this.parser,
    required this.bridge,
  })  : _db = database,
        _ingestion = TransactionIngestionService(database),
        super(const GeebyState());

  final GeebyDatabase _db;
  final EgyptTransactionParser parser;
  final PlatformIngestionBridge bridge;
  final TransactionIngestionService _ingestion;
  final LocalAuthentication _localAuth = LocalAuthentication();
  final GeebyNotificationService _notifications = GeebyNotificationService();

  StreamSubscription<List<Transaction>>? _txSub;
  StreamSubscription<List<UserAccount>>? _accSub;
  StreamSubscription<List<MerchantRule>>? _rulesSub;
  StreamSubscription<List<CategoryBudget>>? _budgetSub;
  StreamSubscription<List<RecurringItem>>? _recurringSub;
  StreamSubscription<List<DebtItem>>? _debtSub;
  StreamSubscription<List<SavingsGoal>>? _goalSub;
  StreamSubscription<RawNotificationEvent>? _liveNotifSub;
  String? _lastCheckedClipboardText;

  String _t(String ar, String en) => state.localeCode == 'en' ? en : ar;

  Future<void> _ensureCycleRecurringReset(SharedPreferences prefs) async {
    final start = state.currentCycleStart;
    final cycleKey = '${start.year}-${start.month}-${start.day}';
    final lastKey = prefs.getString('last_recurring_cycle_key');
    if (lastKey == null) {
      await prefs.setString('last_recurring_cycle_key', cycleKey);
      return;
    }
    if (lastKey != cycleKey) {
      await _db.resetAllRecurringPaid();
      await prefs.setString('last_recurring_cycle_key', cycleKey);
    }
  }

  Future<void> initialize() async {
    final prefs = await SharedPreferences.getInstance();
    final cycleDay = prefs.getInt('billing_cycle_day') ?? 1;
    final budget = prefs.getDouble('monthly_budget') ?? 15000.0;
    final isDark = prefs.getBool('is_dark_mode_v2') ?? false;
    final onboarded = prefs.getBool('onboarding_completed') ?? false;
    final bioLock = prefs.getBool('biometric_lock_enabled') ?? false;
    final fontIndex = prefs.getInt('font_family_v2') ?? 0;
    final font = GeebyFont.values[fontIndex.clamp(0, GeebyFont.values.length - 1)];
    final localeCode = prefs.getString('app_locale_code') ?? 'ar';
    final fxRates = Map<String, double>.from(GeebyState.defaultFxRates);
    final savedFx = prefs.getString('fx_rates_json');
    if (savedFx != null) {
      try {
        final decoded = jsonDecode(savedFx) as Map<String, dynamic>;
        for (final entry in decoded.entries) {
          final v = (entry.value as num?)?.toDouble();
          if (v != null && v > 0) fxRates[entry.key] = v;
        }
      } catch (_) {}
    }

    // Emit persisted onboarding/theme/font immediately BEFORE any permission dialog
    emit(state.copyWith(
      billingCycleStartDay: cycleDay,
      monthlyBudget: budget,
      themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
      fontFamily: font,
      localeCode: localeCode,
      fxRates: fxRates,
      onboardingCompleted: onboarded,
      biometricLockEnabled: bioLock,
      isAppLocked: bioLock,
    ));

    // Only request notification permissions on startup if onboarding was already completed
    if (onboarded) {
      unawaited(_notifications.initialize());
    }

    // Automatically reset paidThisCycle on all recurring bills when a new billing cycle begins
    await _ensureCycleRecurringReset(prefs);

    _txSub = _db.watchAllTransactions().listen((rows) {
      emit(state.copyWith(transactions: rows, isLoading: false));
    });
    _accSub = _db.watchUserAccounts().listen((rows) {
      emit(state.copyWith(userAccounts: rows));
    });
    _rulesSub = _db.watchMerchantRules().listen((rows) {
      emit(state.copyWith(merchantRules: rows));
    });
    _budgetSub = _db.watchBudgets().listen((rows) {
      emit(state.copyWith(budgets: rows));
    });
    _recurringSub = _db.watchRecurringItems().listen((rows) {
      emit(state.copyWith(recurringItems: rows));
    });
    _debtSub = _db.watchDebtItems().listen((rows) {
      emit(state.copyWith(debtItems: rows));
    });
    _goalSub = _db.watchSavingsGoals().listen((rows) {
      emit(state.copyWith(savingsGoals: rows));
    });

    await refreshPlatformStatus();
    await drainNativeQueue();
    await checkClipboardForTransaction();

    _liveNotifSub = bridge.watchLiveNotifications().listen((event) {
      ingestRawMessage(
        rawText: event.text,
        title: event.title,
        packageName: event.packageName,
        timestamp: event.timestamp,
      );
    });
  }

  Future<void> refreshPlatformStatus() async {
    final notifGranted = await bridge.isNotificationAccessGranted();
    final batteryIgnored = await bridge.isBatteryOptimizationIgnored();
    emit(state.copyWith(
      notificationAccessGranted: notifGranted,
      batteryOptimizationIgnored: batteryIgnored,
    ));
  }

  Future<void> openNotificationSettings() =>
      bridge.openNotificationAccessSettings();

  Future<void> openBatterySettings() => bridge.openBatteryOptimizationSettings();

  // Theme & Preferences
  Future<void> togglePrivacyBlur() async {
    emit(state.copyWith(privacyBlurEnabled: !state.privacyBlurEnabled));
    await syncHomeWidget();
  }

  Future<void> toggleThemeMode() async {
    final next =
        state.themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('is_dark_mode_v2', next == ThemeMode.dark);
    emit(state.copyWith(themeMode: next));
  }

  Future<void> setFontFamily(GeebyFont font) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('font_family_v2', font.index);
    emit(state.copyWith(
      fontFamily: font,
      lastStatusMessage: _t(
        'تم تغيير الخط إلى ${font.label}',
        'Font changed to ${font.label}',
      ),
    ));
  }

  Future<void> setLocaleCode(String code) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('app_locale_code', code);
    emit(state.copyWith(
      localeCode: code,
      lastStatusMessage:
          code == 'en' ? 'Language switched to English' : 'تم التحويل للعربية',
    ));
  }

  Future<void> updateFxRate(String currency, double rate) async {
    if (rate <= 0) return;
    final updated = Map<String, double>.from(state.fxRates)
      ..[currency.toUpperCase()] = rate;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('fx_rates_json', jsonEncode(updated));
    emit(state.copyWith(
      fxRates: updated,
      lastStatusMessage: _t(
        'تم تحديث سعر صرف $currency إلى ${rate.toStringAsFixed(2)} ج.م',
        'Updated $currency rate to EGP ${rate.toStringAsFixed(2)}',
      ),
    ));
  }

  Future<void> _checkAllBudgetAlerts(
    String categoryId, {
    required double addedAmount,
    required double prevTotal,
    required double prevCategorySpent,
  }) async {
    final isEn = state.localeCode == 'en';

    // 1. Overall monthly budget crossing check (80% and 100%)
    final monthlyLimit = state.monthlyBudget;
    if (monthlyLimit > 0) {
      final newTotal = prevTotal + addedAmount;
      final prevPct = (prevTotal / monthlyLimit) * 100.0;
      final newPct = (newTotal / monthlyLimit) * 100.0;

      if ((prevPct < 80.0 && newPct >= 80.0) ||
          (prevPct < 100.0 && newPct >= 100.0)) {
        await _notifications.showMonthlyBudgetAlert(
          percentage: newPct,
          spent: newTotal,
          limit: monthlyLimit,
          isEnglish: isEn,
        );
      }
    }

    // 2. Specific category budget crossing check (80% and 100%)
    final budgetMatch =
        state.budgets.where((b) => b.categoryId == categoryId).toList();
    if (budgetMatch.isEmpty) return;
    final limit = budgetMatch.first.monthlyLimit;
    if (limit <= 0) return;

    final newSpent = prevCategorySpent + addedAmount;
    final prevPct = (prevCategorySpent / limit) * 100.0;
    final newPct = (newSpent / limit) * 100.0;

    if ((prevPct < 80.0 && newPct >= 80.0) ||
        (prevPct < 100.0 && newPct >= 100.0)) {
      final cat = CategoriesCatalog.byId(categoryId);
      await _notifications.showBudgetAlert(
        id: categoryId.hashCode.abs() % 1000,
        categoryName: cat.label(isEn),
        percentage: newPct,
        spent: newSpent,
        limit: limit,
        isEnglish: isEn,
      );
    }
  }

  Future<void> setBillingCycleDay(int day) async {
    final clamped = day.clamp(1, 28);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('billing_cycle_day', clamped);
    emit(state.copyWith(billingCycleStartDay: clamped));
  }

  Future<void> setMonthlyBudget(double budget) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('monthly_budget', budget);
    emit(state.copyWith(monthlyBudget: budget));
    if (budget > 0) {
      final spent = state.monthlyExpenses;
      final pct = (spent / budget) * 100.0;
      if (pct >= 80.0) {
        await _notifications.showMonthlyBudgetAlert(
          percentage: pct,
          spent: spent,
          limit: budget,
          isEnglish: state.localeCode == 'en',
        );
      }
    }
  }

  Future<void> completeOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('onboarding_completed', true);
    emit(state.copyWith(onboardingCompleted: true));
    unawaited(_notifications.initialize());
  }

  Future<void> resetAllData() async {
    await _db.clearAllData();
    emit(state.copyWith(
      clearClipboardSuggestion: true,
      lastStatusMessage: _t(
        'تم تصفير جميع البيانات والحسابات بنجاح',
        'All data and accounts reset cleanly',
      ),
    ));
  }

  void _emit(GeebyState next) => emit(next);

  void clearStatusMessage() {
    emit(state.copyWith(clearStatusMessage: true));
  }

  @override
  Future<void> close() async {
    await _txSub?.cancel();
    await _accSub?.cancel();
    await _rulesSub?.cancel();
    await _budgetSub?.cancel();
    await _recurringSub?.cancel();
    await _debtSub?.cancel();
    await _goalSub?.cancel();
    await _liveNotifSub?.cancel();
    return super.close();
  }
}
