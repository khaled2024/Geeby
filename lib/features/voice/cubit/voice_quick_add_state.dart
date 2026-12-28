import 'package:equatable/equatable.dart';

import 'package:geeby/core/services/parser/parsed_transaction.dart';

enum VoiceQuickAddStatus {
  idle,
  listening,
  parsed,
  permissionDenied,
  error,
}

class VoiceDraft extends Equatable {
  const VoiceDraft({
    required this.amount,
    required this.currency,
    required this.direction,
    required this.sourceName,
    required this.categoryId,
    required this.merchant,
    required this.rawTranscript,
    required this.confidence,
    required this.deduplicationHash,
    required this.isDuplicate,
  });

  final double amount;
  final String currency;
  final TransactionDirection direction;
  final String sourceName;
  final String categoryId;
  final String merchant;
  final String rawTranscript;
  final double confidence;
  final String deduplicationHash;
  final bool isDuplicate;

  VoiceDraft copyWith({
    double? amount,
    String? currency,
    TransactionDirection? direction,
    String? sourceName,
    String? categoryId,
    String? merchant,
    String? rawTranscript,
    double? confidence,
    String? deduplicationHash,
    bool? isDuplicate,
  }) {
    return VoiceDraft(
      amount: amount ?? this.amount,
      currency: currency ?? this.currency,
      direction: direction ?? this.direction,
      sourceName: sourceName ?? this.sourceName,
      categoryId: categoryId ?? this.categoryId,
      merchant: merchant ?? this.merchant,
      rawTranscript: rawTranscript ?? this.rawTranscript,
      confidence: confidence ?? this.confidence,
      deduplicationHash: deduplicationHash ?? this.deduplicationHash,
      isDuplicate: isDuplicate ?? this.isDuplicate,
    );
  }

  @override
  List<Object?> get props => [
        amount,
        currency,
        direction,
        sourceName,
        categoryId,
        merchant,
        rawTranscript,
        confidence,
        deduplicationHash,
        isDuplicate,
      ];
}

class VoiceQuickAddState extends Equatable {
  const VoiceQuickAddState({
    this.status = VoiceQuickAddStatus.idle,
    this.localeId = 'ar_EG',
    this.transcript = '',
    this.soundLevel = 0.0,
    this.draft,
    this.errorMessage,
    this.saved = false,
  });

  final VoiceQuickAddStatus status;
  final String localeId; // 'ar_EG' or 'en_US'
  final String transcript;
  final double soundLevel;
  final VoiceDraft? draft;
  final String? errorMessage;
  final bool saved;

  bool get isListening => status == VoiceQuickAddStatus.listening;

  VoiceQuickAddState copyWith({
    VoiceQuickAddStatus? status,
    String? localeId,
    String? transcript,
    double? soundLevel,
    VoiceDraft? draft,
    bool clearDraft = false,
    String? errorMessage,
    bool clearError = false,
    bool? saved,
  }) {
    return VoiceQuickAddState(
      status: status ?? this.status,
      localeId: localeId ?? this.localeId,
      transcript: transcript ?? this.transcript,
      soundLevel: soundLevel ?? this.soundLevel,
      draft: clearDraft ? null : (draft ?? this.draft),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      saved: saved ?? this.saved,
    );
  }

  @override
  List<Object?> get props => [
        status,
        localeId,
        transcript,
        soundLevel,
        draft,
        errorMessage,
        saved,
      ];
}
