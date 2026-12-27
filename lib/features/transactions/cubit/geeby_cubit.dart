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

import '../../../core/database/categories_catalog.dart';
import '../../../core/database/geeby_database.dart';
import '../../../core/deduplication/transaction_deduplicator.dart';
import '../../../core/io/geeby_spreadsheet_service.dart';
import '../../../core/notifications/geeby_notification_service.dart';
import '../../../core/parser/egypt_transaction_parser.dart';
import '../../../core/parser/parsed_transaction.dart';
import '../../../core/platform/ingestion_bridge.dart';
import '../../../core/platform/widget_sync_service.dart';
import '../../../core/theme/geeby_theme.dart';
import 'geeby_state.dart';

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

  Future<void> drainNativeQueue() async {
    final pending = await bridge.drainPendingNotifications();
    for (final item in pending) {
      await ingestRawMessage(
        rawText: item.text,
        title: item.title,
        packageName: item.packageName,
        timestamp: item.timestamp,
      );
    }
  }

  Future<IngestionOutcome> ingestRawMessage({
    required String rawText,
    String? title,
    String? packageName,
    DateTime? timestamp,
  }) async {
    final accounts = await _db.getUserAccounts();
    final rules = await _db.getMerchantRules();

    final ownIds = accounts.map((a) => a.identifier).toList();
    final customCategories = <String, String>{
      for (final r in rules.where((r) => !r.isSelfTransfer))
        r.keyword: r.categoryId,
    };
    final customSelfTransfers =
        rules.where((r) => r.isSelfTransfer).map((r) => r.keyword).toList();

    final parsed = parser.parse(
      rawText: rawText,
      title: title,
      packageName: packageName,
      timestamp: timestamp ?? DateTime.now(),
      userOwnIdentifiers: ownIds,
      customMerchantCategories: customCategories,
      customSelfTransferMerchants: customSelfTransfers,
    );

    final catId = parsed.suggestedCategoryId ?? 'other';
    final prevTotal = state.monthlyExpenses;
    final prevCatSpent = state.expenseByCategory[catId] ?? 0.0;

    final outcome = await _ingestion.ingest(parsed);
    if (outcome == IngestionOutcome.inserted &&
        parsed.direction == TransactionDirection.expense &&
        !parsed.needsReview) {
      await _checkAllBudgetAlerts(
        catId,
        addedAmount: state.toEgp(parsed.amount, parsed.currency),
        prevTotal: prevTotal,
        prevCategorySpent: prevCatSpent,
      );
    }
    final msg = outcome == IngestionOutcome.mergedDuplicate
        ? _t(
            'تم دمج إشعار مكرر تلقائياً بدون احتسابه مرتين',
            'Duplicate notification merged automatically',
          )
        : parsed.needsReview
            ? _t(
                'تمت إضافة عملية لقائمة "تحتاج مراجعة"',
                'Added to "Needs Review"',
              )
            : _t(
                'تم تسجيل ${parsed.amount.toStringAsFixed(0)} ${parsed.currency} من ${parsed.sourceName}',
                'Logged ${parsed.currency} ${parsed.amount.toStringAsFixed(0)} from ${parsed.sourceName}',
              );

    emit(state.copyWith(lastStatusMessage: msg));
    return outcome;
  }

  Future<void> addManualTransaction({
    required double amount,
    required TransactionDirection direction,
    required String categoryId,
    required String sourceName,
    String? merchant,
    String? note,
    String? linkKey,
    DateTime? timestamp,
  }) async {
    final prevTotal = state.monthlyExpenses;
    final prevCatSpent = state.expenseByCategory[categoryId] ?? 0.0;

    await _db.insertTransaction(
      TransactionsCompanion.insert(
        amount: amount,
        direction: direction.index,
        status: const Value('confirmed'),
        sourceName: sourceName,
        secondarySourceName: Value(linkKey),
        merchantOrRecipient: Value(merchant),
        categoryId: Value(categoryId),
        note: Value(note),
        confidence: const Value(1.0),
        timestamp: timestamp ?? DateTime.now(),
      ),
    );
    if (direction == TransactionDirection.expense) {
      await _checkAllBudgetAlerts(
        categoryId,
        addedAmount: amount,
        prevTotal: prevTotal,
        prevCategorySpent: prevCatSpent,
      );
    }
    emit(state.copyWith(
      lastStatusMessage: _t('تمت إضافة المعاملة بنجاح', 'Transaction added'),
    ));
  }

  Future<void> confirmReviewTransaction({
    required Transaction tx,
    required double amount,
    required TransactionDirection direction,
    required String categoryId,
    String? merchant,
    String? note,
    bool learnRule = false,
  }) async {
    final prevTotal = state.monthlyExpenses;
    final prevCatSpent = state.expenseByCategory[categoryId] ?? 0.0;

    await _db.updateTransactionRow(
      TransactionsCompanion(
        id: Value(tx.id),
        amount: Value(amount),
        direction: Value(direction.index),
        categoryId: Value(
          direction == TransactionDirection.selfTransfer
              ? 'self_transfer'
              : categoryId,
        ),
        merchantOrRecipient: Value(merchant ?? tx.merchantOrRecipient),
        note: note != null ? Value(note) : Value(tx.note),
        status: const Value('confirmed'),
        confidence: const Value(1.0),
      ),
    );

    final key = (merchant ?? tx.merchantOrRecipient)?.trim();
    if (learnRule && key != null && key.isNotEmpty) {
      await _db.upsertMerchantRule(
        keyword: key,
        categoryId: categoryId,
        isSelfTransfer: direction == TransactionDirection.selfTransfer,
      );
    }
    if (direction == TransactionDirection.expense &&
        tx.status == 'needs_review') {
      await _checkAllBudgetAlerts(
        categoryId,
        addedAmount: amount,
        prevTotal: prevTotal,
        prevCategorySpent: prevCatSpent,
      );
    }
    emit(state.copyWith(
      lastStatusMessage: _t(
        'تم تأكيد المعاملة وتحديث الشهر',
        'Transaction confirmed & updated',
      ),
    ));
  }

  Future<void> deleteTransaction(int id) async {
    await _db.deleteTransactionById(id);
    emit(state.copyWith(
      lastStatusMessage: _t('تم حذف المعاملة', 'Transaction deleted'),
    ));
  }

  // Accounts
  Future<void> addUserAccount({
    required String name,
    required String bankName,
    required String identifier,
  }) async {
    await _db.addUserAccount(
      UserAccountsCompanion.insert(
        name: name,
        bankName: bankName,
        identifier: identifier,
      ),
    );
    emit(state.copyWith(
      lastStatusMessage: _t('تمت إضافة الحساب الشخصي', 'Account added'),
    ));
  }

  Future<void> updateUserAccount({
    required int id,
    required String name,
    required String bankName,
    required String identifier,
  }) async {
    await _db.updateUserAccount(
      UserAccountsCompanion(
        id: Value(id),
        name: Value(name),
        bankName: Value(bankName),
        identifier: Value(identifier),
      ),
    );
    emit(state.copyWith(
      lastStatusMessage: _t('تم تحديث بيانات الحساب', 'Account updated'),
    ));
  }

  Future<void> deleteUserAccount(int id) => _db.deleteUserAccount(id);

  // Category Budgets
  Future<void> setCategoryBudget(String categoryId, double limit) async {
    await _db.upsertBudget(categoryId, limit);
    emit(state.copyWith(
      lastStatusMessage: _t('تم تحديث ميزانية الفئة', 'Category budget updated'),
    ));
    if (limit > 0) {
      final spent = state.expenseByCategory[categoryId] ?? 0.0;
      final pct = (spent / limit) * 100.0;
      if (pct >= 80.0) {
        final isEn = state.localeCode == 'en';
        final cat = CategoriesCatalog.byId(categoryId);
        await _notifications.showBudgetAlert(
          id: categoryId.hashCode.abs() % 1000,
          categoryName: cat.label(isEn),
          percentage: pct,
          spent: spent,
          limit: limit,
          isEnglish: isEn,
        );
      }
    }
  }

  Future<void> removeCategoryBudget(String categoryId) async {
    await _db.deleteBudget(categoryId);
    emit(state.copyWith(
      lastStatusMessage: _t('تم إزالة سقف الفئة', 'Category cap removed'),
    ));
  }

  // Recurring Commitments (ValU / Credit Card / Subscriptions)
  Future<void> addRecurringItem({
    required String title,
    required double amount,
    required int dueDay,
    required String kind,
    required String provider,
  }) async {
    final id = await _db.addRecurringItem(
      RecurringItemsCompanion.insert(
        title: title,
        amount: amount,
        dueDay: dueDay.clamp(1, 28),
        kind: Value(kind),
        provider: Value(provider),
      ),
    );
    await _notifications.scheduleCommitmentReminder(
      id: id,
      title: title,
      provider: provider,
      amount: amount,
      dueDay: dueDay.clamp(1, 28),
    );
    emit(state.copyWith(
      lastStatusMessage: _t(
        'تمت إضافة الالتزام وجدولة التذكير',
        'Commitment added & reminder scheduled',
      ),
    ));
  }

  Future<void> toggleRecurringPaid(
    RecurringItem item, {
    bool logTransaction = false,
  }) async {
    final nextPaid = !item.paidThisCycle;
    final cycleKey =
        '${state.currentCycleStart.year}-${state.currentCycleStart.month}-${state.currentCycleStart.day}';
    final recurringKey = 'recurring_${item.id}_$cycleKey';

    await _db.toggleRecurringPaid(item.id, nextPaid);
    if (nextPaid && logTransaction) {
      await addManualTransaction(
        amount: item.amount,
        direction: TransactionDirection.expense,
        categoryId: item.kind == 'subscription' ? 'subscriptions' : 'installments',
        sourceName: item.provider,
        merchant: item.title,
        linkKey: recurringKey,
      );
    } else if (!nextPaid) {
      // Reverse the logged expense transaction for this recurring item in the current cycle
      final cycleTxs = state.cycleTransactions;
      Transaction? linked;
      for (final tx in cycleTxs) {
        if (tx.secondarySourceName == recurringKey) {
          linked = tx;
          break;
        }
      }
      // Fallback for items marked paid before dedupHash linking was added
      linked ??= cycleTxs.cast<Transaction?>().firstWhere(
        (tx) =>
            tx != null &&
            tx.direction == TransactionDirection.expense.index &&
            tx.merchantOrRecipient == item.title &&
            tx.sourceName == item.provider &&
            (tx.amount - item.amount).abs() < 0.01,
        orElse: () => null,
      );
      if (linked != null) {
        await _db.deleteTransactionById(linked.id);
      }
      emit(state.copyWith(
        lastStatusMessage: state.localeCode == 'en'
            ? 'Payment reversed & refunded to budget'
            : 'تم إلغاء السداد ورجوع المبلغ للميزانية',
      ));
    } else {
      emit(state.copyWith(
        lastStatusMessage: state.localeCode == 'en'
            ? 'Marked as paid'
            : 'تم تسجيل سداد القسط',
      ));
    }
  }

  Future<void> updateRecurringItem({
    required int id,
    required String title,
    required double amount,
    required int dueDay,
    required String kind,
    required String provider,
  }) async {
    final clampedDay = dueDay.clamp(1, 28);
    await _db.updateRecurringItem(
      RecurringItemsCompanion(
        id: Value(id),
        title: Value(title),
        amount: Value(amount),
        dueDay: Value(clampedDay),
        kind: Value(kind),
        provider: Value(provider),
      ),
    );
    await _notifications.cancelCommitmentReminder(id);
    await _notifications.scheduleCommitmentReminder(
      id: id,
      title: title,
      provider: provider,
      amount: amount,
      dueDay: clampedDay,
    );
    emit(state.copyWith(
      lastStatusMessage: _t('تم تعديل القسط / الاشتراك', 'Commitment updated'),
    ));
  }

  Future<void> deleteRecurringItem(int id) async {
    await _notifications.cancelCommitmentReminder(id);
    await _db.deleteRecurringItem(id);
  }

  // Debts & Split ("ليك وعليك")
  Future<void> addDebtItem({
    required String personName,
    required double amount,
    required bool isOwedToMe,
    required String reason,
  }) async {
    await _db.addDebtItem(
      DebtItemsCompanion.insert(
        personName: personName,
        amount: amount,
        isOwedToMe: Value(isOwedToMe),
        reason: Value(reason),
      ),
    );
    emit(state.copyWith(
      lastStatusMessage: isOwedToMe
          ? _t('تم تسجيل مبلغ لك عند $personName', 'Logged owed to you by $personName')
          : _t('تم تسجيل مبلغ عليك لـ $personName', 'Logged owed to $personName'),
    ));
  }

  Future<void> settleDebtItem(DebtItem item, {bool logTransaction = true}) async {
    final nextSettled = !item.isSettled;
    final debtKey = 'debt_${item.id}';
    await _db.settleDebtItem(item.id, nextSettled);
    if (nextSettled && logTransaction) {
      await addManualTransaction(
        amount: item.amount,
        direction: item.isOwedToMe
            ? TransactionDirection.income
            : TransactionDirection.expense,
        categoryId: item.isOwedToMe ? 'income' : 'other',
        sourceName: 'InstaPay / تسوية',
        merchant: 'تسوية مع ${item.personName}',
        linkKey: debtKey,
      );
    } else if (!nextSettled) {
      Transaction? linked;
      for (final tx in state.transactions) {
        if (tx.secondarySourceName == debtKey) {
          linked = tx;
          break;
        }
      }
      linked ??= state.transactions.cast<Transaction?>().firstWhere(
        (tx) =>
            tx != null &&
            tx.merchantOrRecipient == 'تسوية مع ${item.personName}' &&
            (tx.amount - item.amount).abs() < 0.01,
        orElse: () => null,
      );
      if (linked != null) {
        await _db.deleteTransactionById(linked.id);
      }
      emit(state.copyWith(
        lastStatusMessage: state.localeCode == 'en'
            ? 'Settlement reversed'
            : 'تم إلغاء التسوية ورجوع المبلغ',
      ));
    } else {
      emit(state.copyWith(
        lastStatusMessage: _t('تم تحديث حالة التسوية', 'Settlement updated'),
      ));
    }
  }

  Future<void> updateDebtItem({
    required int id,
    required String personName,
    required double amount,
    required bool isOwedToMe,
    required String reason,
  }) async {
    await _db.updateDebtItem(
      DebtItemsCompanion(
        id: Value(id),
        personName: Value(personName),
        amount: Value(amount),
        isOwedToMe: Value(isOwedToMe),
        reason: Value(reason),
      ),
    );
    emit(state.copyWith(
      lastStatusMessage: _t('تم تحديث البيانات بنجاح', 'Entry updated'),
    ));
  }

  Future<void> deleteDebtItem(int id) => _db.deleteDebtItem(id);

  // Savings Goals & Gam3eya
  Future<void> addSavingsGoal({
    required String title,
    required double targetAmount,
    required double initialSaved,
    required String kind,
  }) async {
    await _db.addSavingsGoal(
      SavingsGoalsCompanion.insert(
        title: title,
        targetAmount: targetAmount,
        savedAmount: Value(initialSaved),
        kind: Value(kind),
      ),
    );
    emit(state.copyWith(
      lastStatusMessage: _t('تم إنشاء هدف التوفير بنجاح', 'Savings goal created'),
    ));
  }

  Future<void> addDepositToGoal(SavingsGoal goal, double deposit) async {
    final updated = (goal.savedAmount + deposit).clamp(0.0, 99999999.0);
    await _db.updateGoalSavedAmount(goal.id, updated);
    emit(state.copyWith(
      lastStatusMessage: _t(
        'تمت إضافة ${deposit.toStringAsFixed(0)} ج.م لـ ${goal.title}',
        'Added EGP ${deposit.toStringAsFixed(0)} to ${goal.title}',
      ),
    ));
  }

  Future<void> updateSavingsGoal({
    required int id,
    required String title,
    required double targetAmount,
    required double savedAmount,
    required String kind,
  }) async {
    await _db.updateSavingsGoal(
      SavingsGoalsCompanion(
        id: Value(id),
        title: Value(title),
        targetAmount: Value(targetAmount),
        savedAmount: Value(savedAmount),
        kind: Value(kind),
      ),
    );
    emit(state.copyWith(
      lastStatusMessage: _t('تم تعديل هدف التوفير', 'Savings goal updated'),
    ));
  }

  Future<void> deleteSavingsGoal(int id) => _db.deleteSavingsGoal(id);

  // Biometric / FaceID Lock
  Future<bool> toggleBiometricLock(bool enable) async {
    try {
      final canCheck = await _localAuth.canCheckBiometrics ||
          await _localAuth.isDeviceSupported();
      if (enable && !canCheck) {
        emit(state.copyWith(
          lastStatusMessage: 'الجهاز لا يدعم FaceID أو البصمة حالياً',
        ));
        return false;
      }
      if (enable) {
        final ok = await _localAuth.authenticate(
          localizedReason: 'تأكيد تفعيل قفل جيبي بالبصمة / FaceID',
          options: const AuthenticationOptions(stickyAuth: true),
        );
        if (!ok) return false;
      }
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('biometric_lock_enabled', enable);
      emit(state.copyWith(
        biometricLockEnabled: enable,
        isAppLocked: false,
        lastStatusMessage:
            enable ? 'تم تفعيل قفل FaceID / البصمة' : 'تم إيقاف القفل',
      ));
      return true;
    } catch (_) {
      emit(state.copyWith(
        lastStatusMessage: 'تعذر التحقق من البصمة على هذا الجهاز',
      ));
      return false;
    }
  }

  Future<void> unlockWithBiometrics() async {
    try {
      final ok = await _localAuth.authenticate(
        localizedReason: 'افتح تطبيق جيبي',
        options: const AuthenticationOptions(stickyAuth: true),
      );
      if (ok) {
        emit(state.copyWith(isAppLocked: false));
      }
    } catch (_) {
      // Allow retry
    }
  }

  void lockIfEnabled() {
    if (state.biometricLockEnabled) {
      emit(state.copyWith(isAppLocked: true));
    }
  }

  // Export Excel (.xlsx 2-sheet) & 2-file CSV & JSON Backup
  GeebySpreadsheetSummaryInput _buildSummaryInput() =>
      GeebySpreadsheetSummaryInput(
        cycleStart: state.currentCycleStart,
        cycleEnd: state.cycleEndForOffset(0),
        monthlyBudget: state.monthlyBudget,
        monthlyExpenses: state.monthlyExpenses,
        monthlyIncome: state.monthlyIncome,
        monthlySelfTransfers: state.monthlySelfTransfers,
        safeToSpendToday: state.safeToSpendToday,
        daysRemaining: state.daysRemainingInCycle,
        expenseByCategory: state.expenseByCategory,
      );

  Future<void> exportExcelWorkbook() async {
    try {
      final rows = await _db.getAllTransactions();
      final bytes = GeebySpreadsheetService.buildExcelWorkbookBytes(
        transactions: rows,
        summary: _buildSummaryInput(),
        isEnglish: state.localeCode == 'en',
      );
      final dir = await getTemporaryDirectory();
      final file = File(p.join(dir.path, 'geeby_report.xlsx'));
      await file.writeAsBytes(bytes, flush: true);
      await Share.shareXFiles(
        [XFile(file.path)],
        subject: _t('تقرير مصاريف جَيْبي (Excel)', 'Geeby Report (Excel)'),
      );
      emit(state.copyWith(
        lastStatusMessage: _t(
          'تم تجهيز ملف Excel بشيتين للمشاركة',
          'Excel workbook (2 sheets) ready to share',
        ),
      ));
    } catch (_) {
      emit(state.copyWith(
        lastStatusMessage:
            _t('تعذر تصدير ملف Excel', 'Could not export Excel file'),
      ));
    }
  }

  Future<void> exportTransactionsCsv() async {
    try {
      final rows = await _db.getAllTransactions();
      final isEn = state.localeCode == 'en';
      final txCsv = GeebySpreadsheetService.buildTransactionsCsv(
        transactions: rows,
        isEnglish: isEn,
      );
      final summaryCsv = GeebySpreadsheetService.buildSummaryCsv(
        summary: _buildSummaryInput(),
        isEnglish: isEn,
      );
      final dir = await getTemporaryDirectory();
      final txFile = File(p.join(dir.path, 'geeby_transactions.csv'));
      final sumFile = File(p.join(dir.path, 'geeby_summary.csv'));
      await txFile.writeAsString(txCsv);
      await sumFile.writeAsString(summaryCsv);
      await Share.shareXFiles(
        [XFile(txFile.path), XFile(sumFile.path)],
        subject: _t('تقارير مصاريف جَيْبي (CSV)', 'Geeby CSV Reports'),
      );
      emit(state.copyWith(
        lastStatusMessage: _t(
          'تم تجهيز ملفي CSV (المعاملات + الملخص)',
          '2 CSV files ready to share',
        ),
      ));
    } catch (_) {
      emit(state.copyWith(
        lastStatusMessage: _t('تعذر تصدير ملف CSV', 'Could not export CSV'),
      ));
    }
  }

  Future<void> importSpreadsheetRows(
    List<ImportPreviewRow> rows, {
    bool skipDuplicates = true,
  }) async {
    var imported = 0;
    var skipped = 0;
    for (final r in rows) {
      if (!r.isValid) {
        skipped++;
        continue;
      }
      if (skipDuplicates && r.isDuplicate) {
        skipped++;
        continue;
      }
      await _db.insertTransaction(
        TransactionsCompanion.insert(
          amount: r.amount,
          currency: Value(r.currency),
          direction: r.direction.index,
          status: const Value('confirmed'),
          sourceName: r.sourceName,
          merchantOrRecipient: Value(r.merchant),
          categoryId: Value(r.categoryId),
          note: Value(r.note),
          timestamp: r.timestamp,
          deduplicationHash: Value(r.deduplicationHash),
        ),
      );
      imported++;
    }
    emit(state.copyWith(
      lastStatusMessage: _t(
        'تم استيراد $imported معاملة${skipped > 0 ? ' (تخطي $skipped)' : ''}',
        'Imported $imported entries${skipped > 0 ? ' ($skipped skipped)' : ''}',
      ),
    ));
    await syncHomeWidget();
  }

  Future<void> syncHomeWidget() async {
    final remaining =
        (state.monthlyBudget - state.monthlyExpenses).clamp(0.0, 99999999.0);
    await GeebyWidgetSyncService.sync(
      safeToSpendToday: state.safeToSpendToday,
      remainingBudget: remaining,
      monthlyExpenses: state.monthlyExpenses,
      daysRemaining: state.daysRemainingInCycle,
      privacyHidden: state.privacyBlurEnabled,
      localeCode: state.localeCode,
    );
  }

  Future<String?> consumePendingShortcutAction() =>
      bridge.consumePendingShortcutAction();

  Future<void> exportJsonBackup() async {
    try {
      final txs = await _db.getAllTransactions();
      final accs = await _db.getUserAccounts();
      final payload = {
        'app': 'Geeby',
        'exportedAt': DateTime.now().toIso8601String(),
        'transactions': txs
            .map((t) => {
                  'amount': t.amount,
                  'currency': t.currency,
                  'direction': t.direction,
                  'status': t.status,
                  'sourceName': t.sourceName,
                  'merchant': t.merchantOrRecipient,
                  'categoryId': t.categoryId,
                  'timestamp': t.timestamp.toIso8601String(),
                })
            .toList(),
        'accounts': accs
            .map((a) => {
                  'name': a.name,
                  'bankName': a.bankName,
                  'identifier': a.identifier,
                })
            .toList(),
      };
      final dir = await getTemporaryDirectory();
      final file = File(p.join(dir.path, 'geeby_backup.json'));
      await file.writeAsString(const JsonEncoder.withIndent('  ').convert(payload));
      await Share.shareXFiles(
        [XFile(file.path)],
        subject: _t('نسخة احتياطية من جَيْبي (JSON)', 'Geeby Backup (JSON)'),
      );
      emit(state.copyWith(
        lastStatusMessage: _t(
          'تم تجهيز النسخة الاحتياطية',
          'Backup ready to share',
        ),
      ));
    } catch (_) {
      emit(state.copyWith(
        lastStatusMessage: _t(
          'تعذر إنشاء النسخة الاحتياطية',
          'Could not create backup',
        ),
      ));
    }
  }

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

  Future<void> addCustomMerchantRule({
    required String keyword,
    required String categoryId,
    required bool isSelfTransfer,
  }) async {
    await _db.upsertMerchantRule(
      keyword: keyword,
      categoryId: isSelfTransfer ? 'self_transfer' : categoryId,
      isSelfTransfer: isSelfTransfer,
    );
    emit(state.copyWith(
      lastStatusMessage: _t('تمت إضافة القاعدة الذكية', 'Smart rule added'),
    ));
  }

  Future<void> deleteMerchantRule(int id) async {
    await _db.deleteMerchantRule(id);
    emit(state.copyWith(
      lastStatusMessage: _t('تم حذف القاعدة', 'Rule deleted'),
    ));
  }

  Future<String?> scanReceiptImage(String imagePath) =>
      bridge.recognizeReceiptText(imagePath);

  Future<void> sendTestNotification() async {
    await _notifications.showTestNotification(
      isEnglish: state.localeCode == 'en',
    );
    emit(state.copyWith(
      lastStatusMessage: _t('تم إرسال إشعار تجريبي', 'Test notification sent'),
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

  Future<void> checkClipboardForTransaction() async {
    try {
      final data = await Clipboard.getData(Clipboard.kTextPlain);
      final text = data?.text?.trim();
      if (text == null ||
          text.length < 10 ||
          text.length > 500 ||
          text == _lastCheckedClipboardText) {
        return;
      }
      _lastCheckedClipboardText = text;

      final accounts = await _db.getUserAccounts();
      final rules = await _db.getMerchantRules();
      final parsed = parser.parse(
        rawText: text,
        timestamp: DateTime.now(),
        userOwnIdentifiers: accounts.map((a) => a.identifier).toList(),
        customMerchantCategories: {
          for (final r in rules.where((r) => !r.isSelfTransfer))
            r.keyword: r.categoryId,
        },
        customSelfTransferMerchants: rules
            .where((r) => r.isSelfTransfer)
            .map((r) => r.keyword)
            .toList(),
      );

      if (parsed.amount > 0 && parsed.confidence >= 0.65) {
        emit(state.copyWith(clipboardSuggestion: parsed));
      }
    } catch (_) {
      // Ignore clipboard permission denial
    }
  }

  Future<void> acceptClipboardSuggestion() async {
    final suggestion = state.clipboardSuggestion;
    if (suggestion == null) return;
    emit(state.copyWith(clearClipboardSuggestion: true));
    await ingestRawMessage(
      rawText: suggestion.rawText,
      title: suggestion.sourceName,
      timestamp: suggestion.timestamp,
    );
  }

  void dismissClipboardSuggestion() {
    emit(state.copyWith(clearClipboardSuggestion: true));
  }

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
