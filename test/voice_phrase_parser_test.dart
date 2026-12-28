import 'package:flutter_test/flutter_test.dart';
import 'package:geeby/core/services/parser/egypt_transaction_parser.dart';
import 'package:geeby/core/services/parser/parsed_transaction.dart';
import 'package:geeby/core/services/parser/voice_phrase_parser.dart';

void main() {
  final parser = VoicePhraseParser(EgyptTransactionParser());

  group('VoicePhraseParser (Phase 2)', () {
    test('parses Egyptian Arabic phrase with Arabic-Indic digits: غدا ١٥٠ جنيه', () {
      final res = parser.parsePhrase(transcript: 'غدا ١٥٠ جنيه');
      expect(res.amount, 150.0);
      expect(res.currency, 'EGP');
      expect(res.direction, TransactionDirection.expense);
      expect(res.suggestedCategoryId, 'food');
      expect(res.sourceName, 'كاش');
    });

    test('parses bare English phrase without currency: coffee 85', () {
      final res = parser.parsePhrase(transcript: 'coffee 85');
      expect(res.amount, 85.0);
      expect(res.currency, 'EGP');
      expect(res.direction, TransactionDirection.expense);
      expect(res.suggestedCategoryId, 'food');
      expect(res.merchantOrRecipient?.toLowerCase(), contains('coffee'));
    });

    test('parses mixed InstaPay utility transfer: تحويل انستا باي 500 للكهرباء', () {
      final res = parser.parsePhrase(transcript: 'تحويل انستا باي 500 للكهرباء');
      expect(res.amount, 500.0);
      expect(res.sourceName, 'InstaPay');
      expect(res.suggestedCategoryId, 'bills');
      expect(res.direction, TransactionDirection.expense);
    });

    test('parses short recharge phrase: شحن 50', () {
      final res = parser.parsePhrase(transcript: 'شحن 50');
      expect(res.amount, 50.0);
      expect(res.suggestedCategoryId, 'bills');
    });

    test('detects self-transfer spoken phrase', () {
      final res = parser.parsePhrase(transcript: 'تحويل لنفسي 2000 انستا باي');
      expect(res.amount, 2000.0);
      expect(res.direction, TransactionDirection.selfTransfer);
      expect(res.suggestedCategoryId, 'self_transfer');
    });

    test('strips command verbs and classifies Egyptian cafeteria phrase', () {
      final res = parser.parsePhrase(transcript: 'زود 50 جنيه في الكفتيريا');
      expect(res.amount, 50.0);
      expect(res.direction, TransactionDirection.expense);
      expect(res.suggestedCategoryId, 'food');
      expect(res.merchantOrRecipient, 'الكفتيريا');
      expect(res.sourceName, 'كاش');
    });
  });
}
