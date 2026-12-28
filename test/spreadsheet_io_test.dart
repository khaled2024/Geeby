import 'dart:convert';
import 'dart:typed_data';

import 'package:excel/excel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geeby/core/data/database/geeby_database.dart';
import 'package:geeby/core/services/deduplication/transaction_deduplicator.dart';
import 'package:geeby/core/services/io/geeby_spreadsheet_service.dart';

void main() {
  group('GeebySpreadsheetService (Phase 1)', () {
    final sampleTx = Transaction(
      id: 1,
      amount: 420.0,
      currency: 'EGP',
      direction: 0,
      status: 'confirmed',
      sourceName: 'InstaPay',
      secondarySourceName: null,
      merchantOrRecipient: 'Breadfast',
      categoryId: 'food',
      accountLast4: null,
      rawText: 'تم تحويل مبلغ 420 ج.م إلى breadfast@instapay',
      confidence: 1.0,
      timestamp: DateTime.utc(2026, 12, 20, 14, 30),
      note: '#breakfast',
      deduplicationHash: null,
    );

    final summaryInput = GeebySpreadsheetSummaryInput(
      cycleStart: DateTime(2026, 12, 1),
      cycleEnd: DateTime(2027, 1, 1),
      monthlyBudget: 15000,
      monthlyExpenses: 420,
      monthlyIncome: 22000,
      monthlySelfTransfers: 2000,
      safeToSpendToday: 1200,
      daysRemaining: 11,
      expenseByCategory: const {'food': 420.0},
    );

    test('exports 2-sheet Excel workbook (Transactions + Summary)', () {
      final bytes = GeebySpreadsheetService.buildExcelWorkbookBytes(
        transactions: [sampleTx],
        summary: summaryInput,
        isEnglish: true,
      );
      expect(bytes, isNotEmpty);

      final decoded = Excel.decodeBytes(bytes);
      expect(decoded.tables.keys, containsAll(['Transactions', 'Summary']));
      expect(decoded.tables['Transactions']!.rows.length, 2); // header + 1 row
      expect(decoded.tables['Summary']!.rows.length, greaterThan(8));
    });

    test('parses CSV, auto-maps columns, and detects duplicates via deduplicationHash', () {
      final csv = GeebySpreadsheetService.buildTransactionsCsv(
        transactions: [sampleTx],
        isEnglish: true,
      );
      final extraRow =
          '${csv}2026-12-21T10:15:00.000Z,85,EGP,expense,Cash,Food & Cafes,Cilantro,confirmed,coffee\n';

      final table = GeebySpreadsheetService.parseSpreadsheetBytes(
        bytes: Uint8List.fromList(utf8.encode(extraRow)),
        fileName: 'geeby_transactions.csv',
      );
      expect(table.headers.length, 9);
      expect(table.rows.length, 2);

      final mapping = GeebySpreadsheetService.autoDetectMapping(table.headers);
      expect(mapping.isValid, isTrue);
      expect(mapping.amountCol, 1);
      expect(mapping.merchantCol, 6);

      final preview = GeebySpreadsheetService.buildImportPreview(
        table: table,
        mapping: mapping,
        existingTransactions: [sampleTx],
      );
      expect(preview.length, 2);
      expect(preview[0].isDuplicate, isTrue);
      expect(preview[1].isDuplicate, isFalse);
      expect(preview[1].amount, 85.0);
      expect(preview[1].merchant, 'Cilantro');
    });

    test('computeDeduplicationHash is deterministic across case and whitespace', () {
      final h1 = computeDeduplicationHash(
        timestamp: DateTime.utc(2026, 12, 20, 14, 30, 5),
        amount: 150,
        currency: 'egp',
        direction: 0,
        merchantOrRecipient: '  Seoudi   Market ',
      );
      final h2 = computeDeduplicationHash(
        timestamp: DateTime.utc(2026, 12, 20, 14, 30, 55),
        amount: 150.00,
        currency: 'EGP',
        direction: 0,
        merchantOrRecipient: 'seoudi market',
      );
      expect(h1, equals(h2));
    });
  });
}
