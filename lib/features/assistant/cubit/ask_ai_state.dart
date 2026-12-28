import 'package:equatable/equatable.dart';

import 'package:geeby/core/services/ai/financial_context_builder.dart';
import 'package:geeby/core/services/parser/parsed_transaction.dart';

class PendingAssistantAction extends Equatable {
  const PendingAssistantAction({
    required this.id,
    required this.amount,
    required this.currency,
    required this.direction,
    required this.categoryId,
    required this.sourceName,
    required this.merchant,
    required this.rawNote,
    this.confirmed = false,
    this.dismissed = false,
  });

  final String id;
  final double amount;
  final String currency;
  final TransactionDirection direction;
  final String categoryId;
  final String sourceName;
  final String merchant;
  final String rawNote;
  final bool confirmed;
  final bool dismissed;

  PendingAssistantAction copyWith({
    bool? confirmed,
    bool? dismissed,
  }) {
    return PendingAssistantAction(
      id: id,
      amount: amount,
      currency: currency,
      direction: direction,
      categoryId: categoryId,
      sourceName: sourceName,
      merchant: merchant,
      rawNote: rawNote,
      confirmed: confirmed ?? this.confirmed,
      dismissed: dismissed ?? this.dismissed,
    );
  }

  @override
  List<Object?> get props => [
        id,
        amount,
        currency,
        direction,
        categoryId,
        sourceName,
        merchant,
        rawNote,
        confirmed,
        dismissed,
      ];
}

class AssistantChatMessage extends Equatable {
  const AssistantChatMessage({
    required this.id,
    required this.isUser,
    required this.text,
    required this.timestamp,
    this.pendingAction,
  });

  final String id;
  final bool isUser;
  final String text;
  final DateTime timestamp;
  final PendingAssistantAction? pendingAction;

  AssistantChatMessage copyWith({
    PendingAssistantAction? pendingAction,
  }) {
    return AssistantChatMessage(
      id: id,
      isUser: isUser,
      text: text,
      timestamp: timestamp,
      pendingAction: pendingAction ?? this.pendingAction,
    );
  }

  @override
  List<Object?> get props => [id, isUser, text, timestamp, pendingAction];
}

class AskAiState extends Equatable {
  const AskAiState({
    this.messages = const [],
    this.isThinking = false,
    this.snapshot,
  });

  final List<AssistantChatMessage> messages;
  final bool isThinking;
  final FinancialContextSnapshot? snapshot;

  AskAiState copyWith({
    List<AssistantChatMessage>? messages,
    bool? isThinking,
    FinancialContextSnapshot? snapshot,
  }) {
    return AskAiState(
      messages: messages ?? this.messages,
      isThinking: isThinking ?? this.isThinking,
      snapshot: snapshot ?? this.snapshot,
    );
  }

  @override
  List<Object?> get props => [messages, isThinking, snapshot];
}
