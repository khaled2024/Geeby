import 'package:drift/drift.dart';

import 'package:geeby/core/data/database/geeby_database.dart';
import 'package:geeby/core/services/parser/arabic_normalizer.dart';
import 'package:geeby/core/services/parser/parsed_transaction.dart';

enum IngestionOutcome {
  inserted,
  mergedDuplicate,
}

/// Computes a deterministic, stable deduplication hash for any transaction
/// (used by live ingestion, manual entries, and CSV/Excel import).
String computeDeduplicationHash({
  required DateTime timestamp,
  required double amount,
  required String currency,
  required int direction,
  String? merchantOrRecipient,
  String? sourceName,
}) {
  final utc = timestamp.toUtc();
  final minuteKey =
      '${utc.year.toString().padLeft(4, '0')}-'
      '${utc.month.toString().padLeft(2, '0')}-'
      '${utc.day.toString().padLeft(2, '0')}T'
      '${utc.hour.toString().padLeft(2, '0')}:'
      '${utc.minute.toString().padLeft(2, '0')}';
  final amtKey = amount.toStringAsFixed(2);
  final curKey = currency.trim().toUpperCase();
  final rawActor = (merchantOrRecipient?.trim().isNotEmpty == true)
      ? merchantOrRecipient!.trim()
      : (sourceName?.trim() ?? '');
  final actorKey = ArabicNormalizer.normalize(rawActor)
      .toLowerCase()
      .replaceAll(RegExp(r'\s+'), ' ');

  final canonical = '$minuteKey|$amtKey|$curKey|$direction|$actorKey';
  return _fnv1aHex(canonical);
}

String _fnv1aHex(String input) {
  var hash = 0x811C9DC5;
  for (final codeUnit in input.codeUnits) {
    hash ^= codeUnit & 0xFF;
    hash = (hash * 0x01000193) & 0xFFFFFFFF;
    hash ^= (codeUnit >> 8) & 0xFF;
    hash = (hash * 0x01000193) & 0xFFFFFFFF;
  }
  // Second pass with reversed bytes for stronger 64-bit-like collision resistance
  var hash2 = 0x9E3779B9;
  for (var i = input.codeUnits.length - 1; i >= 0; i--) {
    hash2 ^= input.codeUnits[i] & 0xFF;
    hash2 = (hash2 * 0x01000193) & 0xFFFFFFFF;
  }
  return '${hash.toRadixString(16).padLeft(8, '0')}'
      '${hash2.toRadixString(16).padLeft(8, '0')}';
}

class TransactionIngestionService {
  TransactionIngestionService(this._db);

  final GeebyDatabase _db;

  /// Inserts a parsed transaction or merges it if a duplicate arrived
  /// from another source (e.g. InstaPay + Bank SMS/Notification) within +/- 3 minutes
  /// or matched an exact deduplicationHash.
  Future<IngestionOutcome> ingest(ParsedTransaction parsed) async {
    final directionIndex = parsed.direction.index;
    final hash = computeDeduplicationHash(
      timestamp: parsed.timestamp,
      amount: parsed.amount,
      currency: parsed.currency,
      direction: directionIndex,
      merchantOrRecipient: parsed.merchantOrRecipient,
      sourceName: parsed.sourceName,
    );

    if (parsed.amount > 0) {
      final exactHashMatch = await _db.findByDeduplicationHash(hash);
      if (exactHashMatch != null) {
        return IngestionOutcome.mergedDuplicate;
      }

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
        final mergedLast4 = existing.accountLast4 ?? parsed.accountLast4;
        final mergedSecondary = existing.sourceName != parsed.sourceName
            ? parsed.sourceName
            : existing.secondarySourceName;

        await _db.updateTransactionRow(
          TransactionsCompanion(
            id: Value(existing.id),
            merchantOrRecipient: Value(mergedMerchant),
            accountLast4: Value(mergedLast4),
            secondarySourceName: Value(mergedSecondary),
            deduplicationHash: Value(existing.deduplicationHash ?? hash),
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
        deduplicationHash: Value(hash),
      ),
    );
    return IngestionOutcome.inserted;
  }
}
