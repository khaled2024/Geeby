import 'package:flutter_test/flutter_test.dart';
import 'package:geeby/core/services/parser/egypt_transaction_parser.dart';
import 'package:geeby/core/services/parser/parsed_transaction.dart';

void main() {
  late EgyptTransactionParser parser;
  final now = DateTime(2026, 12, 26, 14, 30);

  setUp(() {
    parser = EgyptTransactionParser();
  });

  group('EgyptTransactionParser', () {
    test('parses Arabic InstaPay outgoing transfer with Arabic-Indic digits', () {
      final result = parser.parse(
        title: 'InstaPay',
        rawText: 'تم تحويل مبلغ ٨٥٠.٥٠ ج.م إلى ahmed.ali@instapay بنجاح',
        packageName: 'com.egyptianbanks.instapay',
        timestamp: now,
      );

      expect(result.amount, 850.50);
      expect(result.currency, 'EGP');
      expect(result.direction, TransactionDirection.expense);
      expect(result.sourceName, 'InstaPay');
      expect(result.merchantOrRecipient, 'ahmed.ali@instapay');
      expect(result.needsReview, isFalse);
      expect(result.confidence, greaterThanOrEqualTo(0.85));
    });

    test('parses CIB English credit card purchase at Talabat', () {
      final result = parser.parse(
        title: 'CIB Mobile',
        rawText:
            'Your card ending 4821 was debited with EGP 1,240.00 at TALABAT EGYPT on 26/12/2026.',
        packageName: 'com.cib.cibmobile',
        timestamp: now,
      );

      expect(result.amount, 1240.00);
      expect(result.currency, 'EGP');
      expect(result.direction, TransactionDirection.expense);
      expect(result.sourceName, 'CIB');
      expect(result.accountLast4, '4821');
      expect(result.suggestedCategoryId, 'food');
      expect(result.needsReview, isFalse);
    });

    test('parses NBE Arabic incoming salary / deposit', () {
      final result = parser.parse(
        title: 'الأهلي موبايل',
        rawText: 'تم إيداع مبلغ 25,000.00 جنيه في حساب رقم xx9012',
        packageName: 'com.nbe.alahlymobile',
        timestamp: now,
      );

      expect(result.amount, 25000.00);
      expect(result.direction, TransactionDirection.income);
      expect(result.sourceName, 'البنك الأهلي');
      expect(result.accountLast4, '9012');
      expect(result.suggestedCategoryId, 'income');
    });

    test('detects self-transfer automatically when recipient matches user IPA', () {
      final result = parser.parse(
        title: 'InstaPay',
        rawText: 'You transferred EGP 3,000.00 to khaled@instapay successfully.',
        packageName: 'com.egyptianbanks.instapay',
        timestamp: now,
        userOwnIdentifiers: ['khaled@instapay'],
      );

      expect(result.amount, 3000.00);
      expect(result.direction, TransactionDirection.selfTransfer);
      expect(result.isSelfTransferAutoDetected, isTrue);
      expect(result.suggestedCategoryId, 'self_transfer');
    });

    test('routes vague notification without amount to Needs Review', () {
      final result = parser.parse(
        title: 'QNB Egypt',
        rawText: 'تم تنفيذ معاملة جديدة على حسابك البنكي',
        packageName: 'com.qnb.egypt',
        timestamp: now,
      );

      expect(result.amount, 0.0);
      expect(result.needsReview, isTrue);
      expect(result.confidence, lessThan(0.5));
    });

    test('parses foreign currency subscription (Netflix USD)', () {
      final result = parser.parse(
        rawText: 'Purchase of USD 15.99 at NETFLIX.COM on card **7741',
        packageName: 'com.banquemisr.bmOnline',
        timestamp: now,
      );

      expect(result.amount, 15.99);
      expect(result.currency, 'USD');
      expect(result.suggestedCategoryId, 'subscriptions');
      expect(result.accountLast4, '7741');
    });

    test('applies custom learned merchant category rule over defaults', () {
      final result = parser.parse(
        rawText: 'تم خصم 450 ج.م لدى Coffee Lab',
        packageName: 'com.cib.cibmobile',
        timestamp: now,
        customMerchantCategories: {'coffee lab': 'food'},
      );

      expect(result.amount, 450.0);
      expect(result.suggestedCategoryId, 'food');
    });
  });
}
