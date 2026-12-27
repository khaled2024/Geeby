import 'package:equatable/equatable.dart';

enum TransactionDirection {
  expense,
  income,
  selfTransfer,
}

class ParsedTransaction extends Equatable {
  const ParsedTransaction({
    required this.amount,
    required this.currency,
    required this.direction,
    required this.sourceName,
    required this.rawText,
    required this.timestamp,
    required this.confidence,
    this.packageName,
    this.merchantOrRecipient,
    this.accountLast4,
    this.suggestedCategoryId,
    this.isSelfTransferAutoDetected = false,
  });

  final double amount;
  final String currency;
  final TransactionDirection direction;
  final String sourceName;
  final String? packageName;
  final String? merchantOrRecipient;
  final String? accountLast4;
  final String rawText;
  final DateTime timestamp;
  final double confidence;
  final String? suggestedCategoryId;
  final bool isSelfTransferAutoDetected;

  bool get needsReview => confidence < 0.85 || amount <= 0;

  @override
  List<Object?> get props => [
        amount,
        currency,
        direction,
        sourceName,
        packageName,
        merchantOrRecipient,
        accountLast4,
        rawText,
        timestamp,
        confidence,
        suggestedCategoryId,
        isSelfTransferAutoDetected,
      ];
}
