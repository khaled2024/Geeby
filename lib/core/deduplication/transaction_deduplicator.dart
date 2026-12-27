import 'package:drift/drift.dart';

import '../database/geeby_database.dart';
import '../parser/parsed_transaction.dart';

enum IngestionOutcome {
  inserted,
  mergedDuplicate,
}

class TransactionIngestionService {
  TransactionIngestionService(this._db);

  final GeebyDatabase _db;

  /// Inserts a parsed transaction or merges it if a duplicate arrived
  /// from another source (e.g. InstaPay + Bank SMS/Notification) within +/- 3 minutes.
  Future<IngestionOutcome> ingest(ParsedTransaction parsed) async {
    final directionIndex = parsed.direction.index;

    if (parsed.amount > 0) {
      final matches = await _db.findPotentialDuplicates(
        amount: parsed.amount,
        direction: directionIndex,
        timestamp: parsed.timestamp,
      );

      if (matches.isNotEmpty) {
        final existing = matches.first;
        // Merge richer metadata (merchant, last4, secondary source) without double-counting
        final mergedMerchant = (existing.merchantOrRecipient?.isNotEmpty == true)
            ? existing.merchantOrRecipient
            : parsed.merchantOrRecipient;
        final mergedLast4 =
            existing.accountLast4 ?? parsed.accountLast4;
        final mergedSecondary = existing.sourceName != parsed.sourceName
            ? parsed.sourceName
            : existing.secondarySourceName;

        await _db.updateTransactionRow(
          TransactionsCompanion(
            id: Value(existing.id),
            merchantOrRecipient: Value(mergedMerchant),
            accountLast4: Value(mergedLast4),
            secondarySourceName: Value(mergedSecondary),
            confidence: Value(
              parsed.confidence > existing.confidence
                  ? parsed.confidence
                  : existing.confidence,
            ),
          ),
        );
        return IngestionOutcome.mergedDuplicate;
      }
    }

    await _db.insertTransaction(
      TransactionsCompanion.insert(
        amount: parsed.amount,
        currency: Value(parsed.currency),
        direction: directionIndex,
        status: Value(parsed.needsReview ? 'needs_review' : 'confirmed'),
        sourceName: parsed.sourceName,
        merchantOrRecipient: Value(parsed.merchantOrRecipient),
        categoryId: Value(parsed.suggestedCategoryId ?? 'other'),
        accountLast4: Value(parsed.accountLast4),
        rawText: Value(parsed.rawText),
        confidence: Value(parsed.confidence),
        timestamp: parsed.timestamp,
      ),
    );
    return IngestionOutcome.inserted;
  }
}
