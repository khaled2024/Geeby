import 'dart:convert';
import 'dart:typed_data';

import 'package:excel/excel.dart';
import 'package:intl/intl.dart';

import 'package:geeby/core/constants/categories_catalog.dart';
import 'package:geeby/core/data/database/geeby_database.dart';
import 'package:geeby/core/services/deduplication/transaction_deduplicator.dart';
import 'package:geeby/core/services/parser/arabic_normalizer.dart';
import 'package:geeby/core/services/parser/parsed_transaction.dart';

/// Raw parsed spreadsheet grid (first row = headers, remaining rows = data).
class ParsedSpreadsheetTable {
  const ParsedSpreadsheetTable({
    required this.fileName,
    required this.headers,
    required this.rows,
  });

  final String fileName;
  final List<String> headers;
  final List<List<String>> rows;
}

/// Column index mapping for CSV / Excel import (-1 = not mapped).
class ImportColumnMapping {
  const ImportColumnMapping({
    this.dateCol = -1,
    this.amountCol = -1,
    this.currencyCol = -1,
    this.directionCol = -1,
    this.accountCol = -1,
    this.categoryCol = -1,
    this.merchantCol = -1,
    this.noteCol = -1,
  });

  final int dateCol;
  final int amountCol;
  final int currencyCol;
  final int directionCol;
  final int accountCol;
  final int categoryCol;
  final int merchantCol;
  final int noteCol;

  bool get isValid => amountCol >= 0;

  ImportColumnMapping copyWith({
    int? dateCol,
    int? amountCol,
    int? currencyCol,
    int? directionCol,
    int? accountCol,
    int? categoryCol,
    int? merchantCol,
    int? noteCol,
  }) {
    return ImportColumnMapping(
      dateCol: dateCol ?? this.dateCol,
      amountCol: amountCol ?? this.amountCol,
      currencyCol: currencyCol ?? this.currencyCol,
      directionCol: directionCol ?? this.directionCol,
      accountCol: accountCol ?? this.accountCol,
      categoryCol: categoryCol ?? this.categoryCol,
      merchantCol: merchantCol ?? this.merchantCol,
      noteCol: noteCol ?? this.noteCol,
    );
  }
}

/// A single previewed import row with duplicate status.
class ImportPreviewRow {
  const ImportPreviewRow({
    required this.rowIndex,
    required this.timestamp,
    required this.amount,
    required this.currency,
    required this.direction,
    required this.sourceName,
    required this.categoryId,
    required this.merchant,
    required this.note,
    required this.deduplicationHash,
    required this.isDuplicate,
    this.error,
  });

  final int rowIndex;
  final DateTime timestamp;
  final double amount;
  final String currency;
  final TransactionDirection direction;
  final String sourceName;
  final String categoryId;
  final String? merchant;
  final String? note;
  final String deduplicationHash;
  final bool isDuplicate;
  final String? error;

  bool get isValid => error == null && amount > 0;
}

class GeebySpreadsheetSummaryInput {
  const GeebySpreadsheetSummaryInput({
    required this.cycleStart,
    required this.cycleEnd,
    required this.monthlyBudget,
    required this.monthlyExpenses,
    required this.monthlyIncome,
    required this.monthlySelfTransfers,
    required this.safeToSpendToday,
    required this.daysRemaining,
    required this.expenseByCategory,
  });

  final DateTime cycleStart;
  final DateTime cycleEnd;
  final double monthlyBudget;
  final double monthlyExpenses;
  final double monthlyIncome;
  final double monthlySelfTransfers;
  final double safeToSpendToday;
  final int daysRemaining;
  final Map<String, double> expenseByCategory;
}

class GeebySpreadsheetService {
  GeebySpreadsheetService._();

  static const _txHeaders = [
    'date',
    'amount',
    'currency',
    'direction',
    'account',
    'category',
    'merchant',
    'type',
    'rawNote',
  ];

  // ── Export: 2-Sheet Excel (.xlsx) ──
  static Uint8List buildExcelWorkbookBytes({
    required List<Transaction> transactions,
    required GeebySpreadsheetSummaryInput summary,
    bool isEnglish = false,
  }) {
    final excel = Excel.createExcel();
    final defaultSheet = excel.getDefaultSheet() ?? 'Sheet1';
    excel.rename(defaultSheet, 'Transactions');

    final txSheet = excel['Transactions'];
    txSheet.appendRow(_txHeaders.map((h) => TextCellValue(h)).toList());

    for (final tx in transactions) {
      final dir = TransactionDirection.values[tx.direction.clamp(0, 2)];
      final cat = CategoriesCatalog.byId(tx.categoryId);
      final rawNote = [
        if (tx.note != null && tx.note!.trim().isNotEmpty) tx.note!.trim(),
        if (tx.rawText.trim().isNotEmpty) tx.rawText.trim(),
      ].join(' | ');

      txSheet.appendRow([
        TextCellValue(tx.timestamp.toIso8601String()),
        DoubleCellValue(tx.amount),
        TextCellValue(tx.currency),
        TextCellValue(dir.name),
        TextCellValue(tx.sourceName),
        TextCellValue(cat.label(isEnglish)),
        TextCellValue(tx.merchantOrRecipient ?? ''),
        TextCellValue(tx.status),
        TextCellValue(rawNote),
      ]);
    }

    final summarySheet = excel['Summary'];
    final dateFmt = DateFormat('yyyy-MM-dd');
    final remaining =
        (summary.monthlyBudget - summary.monthlyExpenses).clamp(0.0, 99999999.0);

    summarySheet.appendRow([
      TextCellValue(isEnglish ? 'Metric' : 'البند'),
      TextCellValue(isEnglish ? 'Value' : 'القيمة'),
    ]);
    final summaryRows = <(String, CellValue)>[
      (
        isEnglish ? 'Cycle Start' : 'بداية الدورة',
        TextCellValue(dateFmt.format(summary.cycleStart)),
      ),
      (
        isEnglish ? 'Cycle End' : 'نهاية الدورة',
        TextCellValue(dateFmt.format(summary.cycleEnd)),
      ),
      (
        isEnglish ? 'Monthly Budget (EGP)' : 'الميزانية الشهرية (ج.م)',
        DoubleCellValue(summary.monthlyBudget),
      ),
      (
        isEnglish ? 'Actual Outflow (EGP)' : 'إجمالي المصروفات (ج.م)',
        DoubleCellValue(summary.monthlyExpenses),
      ),
      (
        isEnglish ? 'Remaining Budget (EGP)' : 'المتبقي من الميزانية (ج.م)',
        DoubleCellValue(remaining),
      ),
      (
        isEnglish ? 'Total Income (EGP)' : 'إجمالي الدخل (ج.م)',
        DoubleCellValue(summary.monthlyIncome),
      ),
      (
        isEnglish ? 'Self Transfers (EGP)' : 'التحويلات الداخلية (ج.م)',
        DoubleCellValue(summary.monthlySelfTransfers),
      ),
      (
        isEnglish ? 'Safe to Spend Today (EGP)' : 'المتاح تصرفه النهارده (ج.م)',
        DoubleCellValue(summary.safeToSpendToday),
      ),
      (
        isEnglish ? 'Days Remaining' : 'الأيام المتبقية',
        IntCellValue(summary.daysRemaining),
      ),
    ];
    for (final r in summaryRows) {
      summarySheet.appendRow([TextCellValue(r.$1), r.$2]);
    }

    summarySheet.appendRow([TextCellValue(''), TextCellValue('')]);
    summarySheet.appendRow([
      TextCellValue(isEnglish ? 'Category' : 'الفئة'),
      TextCellValue(isEnglish ? 'Spent (EGP)' : 'المصروف (ج.م)'),
      TextCellValue(isEnglish ? 'Share (%)' : 'النسبة (%)'),
    ]);
    final sortedCats = summary.expenseByCategory.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    for (final entry in sortedCats) {
      final cat = CategoriesCatalog.byId(entry.key);
      final pct = summary.monthlyExpenses > 0
          ? (entry.value / summary.monthlyExpenses) * 100
          : 0.0;
      summarySheet.appendRow([
        TextCellValue(cat.label(isEnglish)),
        DoubleCellValue(entry.value),
        TextCellValue('${pct.toStringAsFixed(1)}%'),
      ]);
    }

    final encoded = excel.encode();
    return Uint8List.fromList(encoded ?? const []);
  }

  // ── Export: 2 CSV files (Transactions + Summary) with UTF-8 BOM for Arabic Excel ──
  static String buildTransactionsCsv({
    required List<Transaction> transactions,
    bool isEnglish = false,
  }) {
    final buf = StringBuffer('\uFEFF');
    buf.writeln(_txHeaders.map(_csvEscape).join(','));
    for (final tx in transactions) {
      final dir = TransactionDirection.values[tx.direction.clamp(0, 2)];
      final cat = CategoriesCatalog.byId(tx.categoryId);
      final rawNote = [
        if (tx.note != null && tx.note!.trim().isNotEmpty) tx.note!.trim(),
        if (tx.rawText.trim().isNotEmpty) tx.rawText.trim(),
      ].join(' | ');

      buf.writeln([
        tx.timestamp.toIso8601String(),
        tx.amount.toString(),
        tx.currency,
        dir.name,
        tx.sourceName,
        cat.label(isEnglish),
        tx.merchantOrRecipient ?? '',
        tx.status,
        rawNote,
      ].map(_csvEscape).join(','));
    }
    return buf.toString();
  }

  static String buildSummaryCsv({
    required GeebySpreadsheetSummaryInput summary,
    bool isEnglish = false,
  }) {
    final buf = StringBuffer('\uFEFF');
    final dateFmt = DateFormat('yyyy-MM-dd');
    final remaining =
        (summary.monthlyBudget - summary.monthlyExpenses).clamp(0.0, 99999999.0);

    buf.writeln(
      [isEnglish ? 'Metric' : 'البند', isEnglish ? 'Value' : 'القيمة']
          .map(_csvEscape)
          .join(','),
    );
    final metrics = [
      [isEnglish ? 'Cycle Start' : 'بداية الدورة', dateFmt.format(summary.cycleStart)],
      [isEnglish ? 'Cycle End' : 'نهاية الدورة', dateFmt.format(summary.cycleEnd)],
      [isEnglish ? 'Monthly Budget' : 'الميزانية الشهرية', summary.monthlyBudget.toStringAsFixed(2)],
      [isEnglish ? 'Actual Outflow' : 'إجمالي المصروفات', summary.monthlyExpenses.toStringAsFixed(2)],
      [isEnglish ? 'Remaining Budget' : 'المتبقي من الميزانية', remaining.toStringAsFixed(2)],
      [isEnglish ? 'Total Income' : 'إجمالي الدخل', summary.monthlyIncome.toStringAsFixed(2)],
      [isEnglish ? 'Self Transfers' : 'التحويلات الداخلية', summary.monthlySelfTransfers.toStringAsFixed(2)],
      [isEnglish ? 'Safe to Spend Today' : 'المتاح تصرفه النهارده', summary.safeToSpendToday.toStringAsFixed(2)],
      [isEnglish ? 'Days Remaining' : 'الأيام المتبقية', '${summary.daysRemaining}'],
    ];
    for (final m in metrics) {
      buf.writeln(m.map(_csvEscape).join(','));
    }
    buf.writeln('');
    buf.writeln([
      isEnglish ? 'Category' : 'الفئة',
      isEnglish ? 'Spent (EGP)' : 'المصروف (ج.م)',
      isEnglish ? 'Share (%)' : 'النسبة (%)',
    ].map(_csvEscape).join(','));
    final sortedCats = summary.expenseByCategory.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    for (final entry in sortedCats) {
      final cat = CategoriesCatalog.byId(entry.key);
      final pct = summary.monthlyExpenses > 0
          ? (entry.value / summary.monthlyExpenses) * 100
          : 0.0;
      buf.writeln([
        cat.label(isEnglish),
        entry.value.toStringAsFixed(2),
        '${pct.toStringAsFixed(1)}%',
      ].map(_csvEscape).join(','));
    }
    return buf.toString();
  }

  // ── Import: Parse CSV or Excel (.xlsx) ──
  static ParsedSpreadsheetTable parseSpreadsheetBytes({
    required Uint8List bytes,
    required String fileName,
  }) {
    final lower = fileName.toLowerCase();
    if (lower.endsWith('.xlsx') || lower.endsWith('.xls')) {
      final excel = Excel.decodeBytes(bytes);
      final sheetName = excel.tables.keys.firstWhere(
        (k) => k.toLowerCase().contains('transaction'),
        orElse: () => excel.tables.keys.first,
      );
      final sheet = excel.tables[sheetName];
      if (sheet == null || sheet.rows.isEmpty) {
        return ParsedSpreadsheetTable(
          fileName: fileName,
          headers: const [],
          rows: const [],
        );
      }
      final rawRows = sheet.rows
          .map(
            (r) => r.map((cell) => _cellToString(cell?.value)).toList(),
          )
          .where((r) => r.any((v) => v.trim().isNotEmpty))
          .toList();
      if (rawRows.isEmpty) {
        return ParsedSpreadsheetTable(
          fileName: fileName,
          headers: const [],
          rows: const [],
        );
      }
      return ParsedSpreadsheetTable(
        fileName: fileName,
        headers: rawRows.first,
        rows: rawRows.skip(1).toList(),
      );
    }

    // Default: CSV
    var content = utf8.decode(bytes, allowMalformed: true);
    if (content.startsWith('\uFEFF')) {
      content = content.substring(1);
    }
    final parsed = _parseCsvRows(content)
        .where((r) => r.any((v) => v.trim().isNotEmpty))
        .toList();
    if (parsed.isEmpty) {
      return ParsedSpreadsheetTable(
        fileName: fileName,
        headers: const [],
        rows: const [],
      );
    }
    return ParsedSpreadsheetTable(
      fileName: fileName,
      headers: parsed.first,
      rows: parsed.skip(1).toList(),
    );
  }

  static ImportColumnMapping autoDetectMapping(List<String> headers) {
    int find(List<String> keywords) {
      for (var i = 0; i < headers.length; i++) {
        final norm = ArabicNormalizer.normalize(headers[i]).toLowerCase();
        for (final k in keywords) {
          if (norm == k || norm.contains(k)) return i;
        }
      }
      return -1;
    }

    return ImportColumnMapping(
      dateCol: find(['date', 'timestamp', 'time', 'تاريخ', 'التاريخ']),
      amountCol: find(['amount', 'value', 'total', 'مبلغ', 'المبلغ', 'القيمه']),
      currencyCol: find(['currency', 'curr', 'عمله', 'العمله']),
      directionCol: find(['direction', 'flow', 'اتجاه', 'الاتجاه', 'نوع']),
      accountCol: find(['account', 'source', 'bank', 'wallet', 'حساب', 'مصدر', 'بنك']),
      categoryCol: find(['category', 'cat', 'فئه', 'الفئه', 'تصنيف']),
      merchantCol: find(['merchant', 'recipient', 'payee', 'title', 'تاجر', 'التاجر', 'جهه', 'الجهه', 'وصف']),
      noteCol: find(['rawnote', 'note', 'memo', 'raw', 'ملاحظه', 'الملاحظه']),
    );
  }

  static List<ImportPreviewRow> buildImportPreview({
    required ParsedSpreadsheetTable table,
    required ImportColumnMapping mapping,
    required List<Transaction> existingTransactions,
  }) {
    final existingHashes = <String>{};
    for (final tx in existingTransactions) {
      if (tx.deduplicationHash != null && tx.deduplicationHash!.isNotEmpty) {
        existingHashes.add(tx.deduplicationHash!);
      }
      existingHashes.add(
        computeDeduplicationHash(
          timestamp: tx.timestamp,
          amount: tx.amount,
          currency: tx.currency,
          direction: tx.direction,
          merchantOrRecipient: tx.merchantOrRecipient,
          sourceName: tx.sourceName,
        ),
      );
    }

    final seenInFile = <String>{};
    final result = <ImportPreviewRow>[];

    for (var i = 0; i < table.rows.length; i++) {
      final row = table.rows[i];
      String readCol(int idx) =>
          (idx >= 0 && idx < row.length) ? row[idx].trim() : '';

      final rawAmount = ArabicNormalizer.normalize(readCol(mapping.amountCol))
          .replaceAll(',', '')
          .replaceAll(RegExp(r'[^\d.\-]'), '');
      final parsedAmount = double.tryParse(rawAmount) ?? 0.0;
      final absAmount = parsedAmount.abs();

      final dateRaw = readCol(mapping.dateCol);
      final parsedDate = _parseDateFlexible(dateRaw) ?? DateTime.now();

      final currencyRaw = readCol(mapping.currencyCol).toUpperCase();
      final currency = currencyRaw.isEmpty ? 'EGP' : currencyRaw;

      final dirRaw = readCol(mapping.directionCol);
      final direction = _parseDirection(dirRaw, parsedAmount);

      final accountRaw = readCol(mapping.accountCol);
      final sourceName = accountRaw.isEmpty ? 'Import' : accountRaw;

      final merchantRaw = readCol(mapping.merchantCol);
      final merchant = merchantRaw.isEmpty ? null : merchantRaw;

      final catRaw = readCol(mapping.categoryCol);
      final categoryId = _matchCategoryId(catRaw, direction);

      final noteRaw = readCol(mapping.noteCol);
      final note = noteRaw.isEmpty ? null : noteRaw;

      final hash = computeDeduplicationHash(
        timestamp: parsedDate,
        amount: absAmount,
        currency: currency,
        direction: direction.index,
        merchantOrRecipient: merchant,
        sourceName: sourceName,
      );

      final isDup = existingHashes.contains(hash) || seenInFile.contains(hash);
      if (absAmount > 0) {
        seenInFile.add(hash);
      }

      result.add(
        ImportPreviewRow(
          rowIndex: i + 2,
          timestamp: parsedDate,
          amount: absAmount,
          currency: currency,
          direction: direction,
          sourceName: sourceName,
          categoryId: categoryId,
          merchant: merchant,
          note: note,
          deduplicationHash: hash,
          isDuplicate: isDup,
          error: absAmount <= 0 ? 'Invalid amount' : null,
        ),
      );
    }

    return result;
  }

  static TransactionDirection _parseDirection(String raw, double signedAmount) {
    final norm = ArabicNormalizer.normalize(raw).toLowerCase();
    if (norm.contains('self') ||
        norm.contains('transfer') ||
        norm.contains('داخلي') ||
        norm.contains('تحويل')) {
      return TransactionDirection.selfTransfer;
    }
    if (norm.contains('income') ||
        norm.contains('inflow') ||
        norm.contains('credit') ||
        norm.contains('دخل') ||
        norm.contains('ايداع')) {
      return TransactionDirection.income;
    }
    if (norm.contains('expense') ||
        norm.contains('outflow') ||
        norm.contains('debit') ||
        norm.contains('صرف') ||
        norm.contains('مصروف')) {
      return TransactionDirection.expense;
    }
    if (signedAmount < 0) return TransactionDirection.expense;
    return TransactionDirection.expense;
  }

  static String _matchCategoryId(String raw, TransactionDirection dir) {
    if (dir == TransactionDirection.income) return 'income';
    if (dir == TransactionDirection.selfTransfer) return 'self_transfer';
    if (raw.trim().isEmpty) return 'other';
    final norm = ArabicNormalizer.normalize(raw).toLowerCase();
    for (final cat in CategoriesCatalog.all) {
      if (cat.id == norm ||
          ArabicNormalizer.normalize(cat.nameAr).toLowerCase() == norm ||
          cat.nameEn.toLowerCase() == norm) {
        return cat.id;
      }
    }
    return 'other';
  }

  static DateTime? _parseDateFlexible(String raw) {
    if (raw.isEmpty) return null;
    final direct = DateTime.tryParse(raw);
    if (direct != null) return direct;

    for (final pattern in const [
      'dd/MM/yyyy HH:mm',
      'dd/MM/yyyy',
      'yyyy/MM/dd HH:mm',
      'yyyy/MM/dd',
      'MM/dd/yyyy',
      'dd-MM-yyyy',
    ]) {
      try {
        return DateFormat(pattern).parse(raw);
      } catch (_) {}
    }
    return null;
  }

  static String _cellToString(CellValue? value) {
    if (value == null) return '';
    return switch (value) {
      TextCellValue(:final value) => value.toString(),
      IntCellValue(:final value) => value.toString(),
      DoubleCellValue(:final value) => value.toString(),
      BoolCellValue(:final value) => value.toString(),
      DateCellValue(:final year, :final month, :final day) =>
        DateTime(year, month, day).toIso8601String(),
      DateTimeCellValue(
        :final year,
        :final month,
        :final day,
        :final hour,
        :final minute,
        :final second
      ) =>
        DateTime(year, month, day, hour, minute, second).toIso8601String(),
      _ => value.toString(),
    };
  }

  static String _csvEscape(String value) {
    final needsQuote = value.contains(',') ||
        value.contains('"') ||
        value.contains('\n') ||
        value.contains('\r');
    if (!needsQuote) return value;
    return '"${value.replaceAll('"', '""')}"';
  }

  static List<List<String>> _parseCsvRows(String input) {
    final rows = <List<String>>[];
    var row = <String>[];
    final field = StringBuffer();
    var inQuotes = false;

    for (var i = 0; i < input.length; i++) {
      final ch = input[i];
      if (inQuotes) {
        if (ch == '"') {
          if (i + 1 < input.length && input[i + 1] == '"') {
            field.write('"');
            i++;
          } else {
            inQuotes = false;
          }
        } else {
          field.write(ch);
        }
      } else {
        if (ch == '"') {
          inQuotes = true;
        } else if (ch == ',') {
          row.add(field.toString());
          field.clear();
        } else if (ch == '\r') {
          if (i + 1 < input.length && input[i + 1] == '\n') i++;
          row.add(field.toString());
          field.clear();
          rows.add(row);
          row = <String>[];
        } else if (ch == '\n') {
          row.add(field.toString());
          field.clear();
          rows.add(row);
          row = <String>[];
        } else {
          field.write(ch);
        }
      }
    }
    if (field.isNotEmpty || row.isNotEmpty) {
      row.add(field.toString());
      rows.add(row);
    }
    return rows;
  }
}
