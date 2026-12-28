part of '../geeby_cubit.dart';

extension GeebyCubitIoSecurity on GeebyCubit {
  Future<bool> toggleBiometricLock(bool enable) async {
    try {
      final canCheck = await _localAuth.canCheckBiometrics ||
          await _localAuth.isDeviceSupported();
      if (enable && !canCheck) {
        _emit(state.copyWith(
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
      _emit(state.copyWith(
        biometricLockEnabled: enable,
        isAppLocked: false,
        lastStatusMessage:
            enable ? 'تم تفعيل قفل FaceID / البصمة' : 'تم إيقاف القفل',
      ));
      return true;
    } catch (_) {
      _emit(state.copyWith(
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
        _emit(state.copyWith(isAppLocked: false));
      }
    } catch (_) {
      // Allow retry
    }
  }

  void lockIfEnabled() {
    if (state.biometricLockEnabled) {
      _emit(state.copyWith(isAppLocked: true));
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
      _emit(state.copyWith(
        lastStatusMessage: _t(
          'تم تجهيز ملف Excel بشيتين للمشاركة',
          'Excel workbook (2 sheets) ready to share',
        ),
      ));
    } catch (_) {
      _emit(state.copyWith(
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
      _emit(state.copyWith(
        lastStatusMessage: _t(
          'تم تجهيز ملفي CSV (المعاملات + الملخص)',
          '2 CSV files ready to share',
        ),
      ));
    } catch (_) {
      _emit(state.copyWith(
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
    _emit(state.copyWith(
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
      _emit(state.copyWith(
        lastStatusMessage: _t(
          'تم تجهيز النسخة الاحتياطية',
          'Backup ready to share',
        ),
      ));
    } catch (_) {
      _emit(state.copyWith(
        lastStatusMessage: _t(
          'تعذر إنشاء النسخة الاحتياطية',
          'Could not create backup',
        ),
      ));
    }
  }


  Future<String?> scanReceiptImage(String imagePath) =>
      bridge.recognizeReceiptText(imagePath);

  Future<void> sendTestNotification() async {
    await _notifications.showTestNotification(
      isEnglish: state.localeCode == 'en',
    );
    _emit(state.copyWith(
      lastStatusMessage: _t('تم إرسال إشعار تجريبي', 'Test notification sent'),
    ));
  }

}
