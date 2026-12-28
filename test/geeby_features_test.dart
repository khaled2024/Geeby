import 'package:flutter_test/flutter_test.dart';
import 'package:geeby/core/data/database/geeby_database.dart';
import 'package:geeby/core/services/parser/parsed_transaction.dart';
import 'package:geeby/app/cubit/geeby_state.dart';

void main() {
  group('Multi-Currency FX, Safe-to-Spend, and Trips #Tags', () {
    test('converts USD and EUR transactions to EGP accurately in monthlyExpenses', () {
      final now = DateTime.now();
      final state = GeebyState(
        monthlyBudget: 20000,
        fxRates: const {'EGP': 1.0, 'USD': 50.0, 'EUR': 55.0},
        transactions: [
          Transaction(
            id: 1,
            amount: 500,
            currency: 'EGP',
            direction: TransactionDirection.expense.index,
            status: 'confirmed',
            sourceName: 'InstaPay',
            categoryId: 'food',
            rawText: '',
            confidence: 1.0,
            timestamp: now,
          ),
          Transaction(
            id: 2,
            amount: 10,
            currency: 'USD',
            direction: TransactionDirection.expense.index,
            status: 'confirmed',
            sourceName: 'CIB',
            categoryId: 'subscriptions',
            rawText: '',
            confidence: 1.0,
            timestamp: now,
          ),
        ],
      );

      // 500 EGP + (10 USD * 50) = 1,000 EGP
      expect(state.monthlyExpenses, 1000.0);
      expect(state.todayExpensesEgp, 1000.0);
      expect(state.safeToSpendToday, greaterThanOrEqualTo(0));
    });

    test('extracts #tags from transaction notes for Trips & Events', () {
      final now = DateTime.now();
      final state = GeebyState(
        transactions: [
          Transaction(
            id: 1,
            amount: 1200,
            currency: 'EGP',
            direction: TransactionDirection.expense.index,
            status: 'confirmed',
            sourceName: 'كاش',
            categoryId: 'transport',
            rawText: '',
            confidence: 1.0,
            timestamp: now,
            note: '#سفرية_دهب',
          ),
          Transaction(
            id: 2,
            amount: 800,
            currency: 'EGP',
            direction: TransactionDirection.expense.index,
            status: 'confirmed',
            sourceName: 'InstaPay',
            categoryId: 'food',
            rawText: '',
            confidence: 1.0,
            timestamp: now,
            note: 'غدا مع الصحاب #سفرية_دهب',
          ),
        ],
      );

      expect(state.transactionsByTag.containsKey('#سفرية_دهب'), isTrue);
      expect(state.transactionsByTag['#سفرية_دهب']!.length, 2);
    });

    test('paying a monthly subscription today rebalances daily allowance instead of zeroing it out', () {
      final now = DateTime.now();
      final state = GeebyState(
        monthlyBudget: 13000,
        transactions: [
          Transaction(
            id: 1,
            amount: 2000,
            currency: 'EGP',
            direction: TransactionDirection.expense.index,
            status: 'confirmed',
            sourceName: 'CIB',
            categoryId: 'subscriptions',
            rawText: '',
            confidence: 1.0,
            timestamp: now,
          ),
        ],
      );

      // 13,000 - 2,000 = 11,000 free across remaining days -> safeToSpendToday > 0!
      expect(state.freeToSpendRemaining, 11000.0);
      expect(state.todayVariableExpensesEgp, 0.0);
      expect(state.safeToSpendToday, greaterThan(0));
      expect(state.isTodayAllowanceExhausted, isFalse);
    });
  });
}
