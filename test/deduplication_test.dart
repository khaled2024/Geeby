import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geeby/core/data/database/geeby_database.dart';
import 'package:geeby/core/services/deduplication/transaction_deduplicator.dart';
import 'package:geeby/core/services/parser/egypt_transaction_parser.dart';

void main() {
  late GeebyDatabase db;
  late TransactionIngestionService ingestionService;
  late EgyptTransactionParser parser;

  setUp(() {
    db = GeebyDatabase(NativeDatabase.memory());
    ingestionService = TransactionIngestionService(db);
    parser = EgyptTransactionParser();
  });

  tearDown(() async {
    await db.close();
  });

  test('merges InstaPay and CIB notifications for the same transfer within 3 minutes', () async {
    final t1 = DateTime(2026, 12, 26, 12, 1, 58);
    final t2 = DateTime(2026, 12, 26, 12, 2, 4); // Crosses minute boundary!

    final instapay = parser.parse(
      title: 'InstaPay',
      rawText: 'تم تحويل مبلغ 1,500.00 ج.م إلى mohamed@instapay بنجاح',
      packageName: 'com.egyptianbanks.instapay',
      timestamp: t1,
    );

    final cib = parser.parse(
      title: 'CIB Mobile',
      rawText: 'Your account ending 4821 was debited with EGP 1,500.00.',
      packageName: 'com.cib.cibmobile',
      timestamp: t2,
    );

    final out1 = await ingestionService.ingest(instapay);
    final out2 = await ingestionService.ingest(cib);

    expect(out1, IngestionOutcome.inserted);
    expect(out2, IngestionOutcome.mergedDuplicate);

    final rows = await db.watchAllTransactions().first;
    expect(rows.length, 1);
    expect(rows.first.amount, 1500.0);
    expect(rows.first.sourceName, 'InstaPay');
    expect(rows.first.secondarySourceName, 'CIB');
    expect(rows.first.merchantOrRecipient, 'mohamed@instapay');
    expect(rows.first.accountLast4, '4821');
  });
}
