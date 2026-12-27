import 'package:flutter_test/flutter_test.dart';
import 'package:geeby/core/ai/financial_context_builder.dart';
import 'package:geeby/core/database/geeby_database.dart';
import 'package:geeby/features/transactions/cubit/geeby_state.dart';

void main() {
  group('FinancialContextBuilder (Phase 2 — Strict Grounding)', () {
    test('builds exact structured JSON metrics without raw SMS text', () {
      final now = DateTime.now();
      final state = GeebyState(
        monthlyBudget: 15000,
        billingCycleStartDay: 1,
        transactions: [
          Transaction(
            id: 1,
            amount: 1200,
            currency: 'EGP',
            direction: 0,
            status: 'confirmed',
            sourceName: 'CIB',
            secondarySourceName: null,
            merchantOrRecipient: 'Seoudi Market',
            categoryId: 'groceries',
            accountLast4: '4821',
            rawText: 'SECRET RAW BANK SMS 4821',
            confidence: 1.0,
            timestamp: now,
            note: null,
            deduplicationHash: null,
          ),
          Transaction(
            id: 2,
            amount: 3000,
            currency: 'EGP',
            direction: 2, // selfTransfer — must be excluded from expenses
            status: 'confirmed',
            sourceName: 'InstaPay',
            secondarySourceName: null,
            merchantOrRecipient: 'khaled@instapay',
            categoryId: 'self_transfer',
            accountLast4: null,
            rawText: 'SECRET RAW INSTAPAY SMS',
            confidence: 1.0,
            timestamp: now,
            note: null,
            deduplicationHash: null,
          ),
        ],
      );

      final snap = FinancialContextBuilder.build(state);
      final json = snap.toStructuredJson();

      expect(snap.actualExpensesEgp, 1200.0);
      expect(snap.remainingBudgetEgp, 13800.0);
      expect(snap.selfTransfersEgp, 3000.0);
      expect(snap.topCategories.first.categoryId, 'groceries');
      expect(json.toString(), isNot(contains('SECRET RAW')));
      expect(json['budget']['actualExpensesEgp'], 1200.0);
      expect(json['cashflow']['selfTransfersExcludedEgp'], 3000.0);
    });
  });
}
