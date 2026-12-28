part of '../geeby_cubit.dart';

extension GeebyCubitPlanning on GeebyCubit {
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
    _emit(state.copyWith(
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
    _emit(state.copyWith(
      lastStatusMessage: _t('تم تحديث بيانات الحساب', 'Account updated'),
    ));
  }

  Future<void> deleteUserAccount(int id) => _db.deleteUserAccount(id);

  // Category Budgets
  Future<void> setCategoryBudget(String categoryId, double limit) async {
    await _db.upsertBudget(categoryId, limit);
    _emit(state.copyWith(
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
    _emit(state.copyWith(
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
    _emit(state.copyWith(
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
      _emit(state.copyWith(
        lastStatusMessage: state.localeCode == 'en'
            ? 'Payment reversed & refunded to budget'
            : 'تم إلغاء السداد ورجوع المبلغ للميزانية',
      ));
    } else {
      _emit(state.copyWith(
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
    _emit(state.copyWith(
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
    _emit(state.copyWith(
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
      _emit(state.copyWith(
        lastStatusMessage: state.localeCode == 'en'
            ? 'Settlement reversed'
            : 'تم إلغاء التسوية ورجوع المبلغ',
      ));
    } else {
      _emit(state.copyWith(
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
    _emit(state.copyWith(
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
    _emit(state.copyWith(
      lastStatusMessage: _t('تم إنشاء هدف التوفير بنجاح', 'Savings goal created'),
    ));
  }

  Future<void> addDepositToGoal(SavingsGoal goal, double deposit) async {
    final updated = (goal.savedAmount + deposit).clamp(0.0, 99999999.0);
    await _db.updateGoalSavedAmount(goal.id, updated);
    _emit(state.copyWith(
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
    _emit(state.copyWith(
      lastStatusMessage: _t('تم تعديل هدف التوفير', 'Savings goal updated'),
    ));
  }

  Future<void> deleteSavingsGoal(int id) => _db.deleteSavingsGoal(id);

  // Biometric / FaceID Lock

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
    _emit(state.copyWith(
      lastStatusMessage: _t('تمت إضافة القاعدة الذكية', 'Smart rule added'),
    ));
  }

  Future<void> deleteMerchantRule(int id) async {
    await _db.deleteMerchantRule(id);
    _emit(state.copyWith(
      lastStatusMessage: _t('تم حذف القاعدة', 'Rule deleted'),
    ));
  }

}
