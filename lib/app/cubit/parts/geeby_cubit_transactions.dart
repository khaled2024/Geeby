part of '../geeby_cubit.dart';

extension GeebyCubitTransactions on GeebyCubit {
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

    _emit(state.copyWith(lastStatusMessage: msg));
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
    _emit(state.copyWith(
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
    _emit(state.copyWith(
      lastStatusMessage: _t(
        'تم تأكيد المعاملة وتحديث الشهر',
        'Transaction confirmed & updated',
      ),
    ));
  }

  Future<void> deleteTransaction(int id) async {
    await _db.deleteTransactionById(id);
    _emit(state.copyWith(
      lastStatusMessage: _t('تم حذف المعاملة', 'Transaction deleted'),
    ));
  }

  // Accounts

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
        _emit(state.copyWith(clipboardSuggestion: parsed));
      }
    } catch (_) {
      // Ignore clipboard permission denial
    }
  }

  Future<void> acceptClipboardSuggestion() async {
    final suggestion = state.clipboardSuggestion;
    if (suggestion == null) return;
    _emit(state.copyWith(clearClipboardSuggestion: true));
    await ingestRawMessage(
      rawText: suggestion.rawText,
      title: suggestion.sourceName,
      timestamp: suggestion.timestamp,
    );
  }

  void dismissClipboardSuggestion() {
    _emit(state.copyWith(clearClipboardSuggestion: true));
  }

}
