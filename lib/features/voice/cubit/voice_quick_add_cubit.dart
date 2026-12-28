import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:speech_to_text/speech_to_text.dart';

import 'package:geeby/core/services/deduplication/transaction_deduplicator.dart';
import 'package:geeby/core/services/parser/parsed_transaction.dart';
import 'package:geeby/core/services/parser/voice_phrase_parser.dart';
import 'package:geeby/app/cubit/geeby_cubit.dart';
import 'package:geeby/features/voice/cubit/voice_quick_add_state.dart';

class VoiceQuickAddCubit extends Cubit<VoiceQuickAddState> {
  VoiceQuickAddCubit({
    required GeebyCubit geebyCubit,
    SpeechToText? speechToText,
    String initialLocaleId = 'ar_EG',
  })  : _geeby = geebyCubit,
        _speech = speechToText ?? SpeechToText(),
        _voiceParser = VoicePhraseParser(geebyCubit.parser),
        super(VoiceQuickAddState(localeId: initialLocaleId));

  final GeebyCubit _geeby;
  final SpeechToText _speech;
  final VoicePhraseParser _voiceParser;
  bool _speechReady = false;
  List<LocaleName> _availableLocales = const [];

  String _resolveLocaleId(String preferred) {
    if (_availableLocales.isEmpty) return preferred;
    final target = preferred.toLowerCase().replaceAll('-', '_');
    // 1. Exact match (handles both ar-EG on iOS and ar_EG on Android)
    for (final loc in _availableLocales) {
      if (loc.localeId.toLowerCase().replaceAll('-', '_') == target) {
        return loc.localeId;
      }
    }
    // 2. Same language prefix fallback (e.g. ar_SA / ar_AE / en_GB)
    final langPrefix = target.split('_').first;
    for (final loc in _availableLocales) {
      final norm = loc.localeId.toLowerCase().replaceAll('-', '_');
      if (norm.startsWith('${langPrefix}_') || norm == langPrefix) {
        return loc.localeId;
      }
    }
    return preferred;
  }

  void setLocale(String localeId) {
    if (state.localeId == localeId) return;
    emit(state.copyWith(localeId: localeId, clearError: true));
  }

  Future<void> startListening() async {
    emit(state.copyWith(clearError: true, clearDraft: true, transcript: ''));
    try {
      if (!_speechReady) {
        _speechReady = await _speech.initialize(
          onError: (err) {
            if (isClosed) return;
            final denied = err.errorMsg.toLowerCase().contains('permission') ||
                err.errorMsg.toLowerCase().contains('denied');
            emit(state.copyWith(
              status: denied
                  ? VoiceQuickAddStatus.permissionDenied
                  : VoiceQuickAddStatus.error,
              errorMessage: err.errorMsg,
            ));
          },
          onStatus: (status) {
            if (isClosed) return;
            if ((status == 'done' || status == 'notListening') &&
                state.status == VoiceQuickAddStatus.listening) {
              if (state.transcript.trim().isNotEmpty) {
                parseTranscript(state.transcript);
              } else {
                emit(state.copyWith(status: VoiceQuickAddStatus.idle));
              }
            }
          },
        );
        if (_speechReady) {
          _availableLocales = await _speech.locales();
        }
      }

      if (!_speechReady) {
        emit(state.copyWith(status: VoiceQuickAddStatus.permissionDenied));
        return;
      }

      final resolvedLocale = _resolveLocaleId(state.localeId);

      emit(state.copyWith(
        status: VoiceQuickAddStatus.listening,
        transcript: '',
        soundLevel: 0,
      ));

      await _speech.listen(
        listenOptions: SpeechListenOptions(
          localeId: resolvedLocale,
          listenMode: ListenMode.dictation,
          listenFor: const Duration(seconds: 25),
          pauseFor: const Duration(seconds: 3),
          partialResults: true,
          onDevice: false,
          cancelOnError: false,
          autoPunctuation: false,
          enableHapticFeedback: true,
          contextualPhrases: const [
            'InstaPay',
            'انستا باي',
            'جنيه',
            'ValU',
            'فاليو',
            'فوري',
            'طلبات',
            'كارفور',
            'سعودي',
            'أوبر',
            'بنزين',
            'كهرباء',
            'شحن',
            'كاش',
            'coffee',
            'lunch',
          ],
        ),
        onSoundLevelChange: (level) {
          if (!isClosed) {
            emit(state.copyWith(soundLevel: level.clamp(0.0, 12.0)));
          }
        },
        onResult: (result) {
          if (isClosed) return;
          final text = result.recognizedWords.trim();
          emit(state.copyWith(transcript: text));
          if (result.finalResult && text.isNotEmpty) {
            parseTranscript(text);
          }
        },
      );
    } catch (_) {
      if (!isClosed) {
        emit(state.copyWith(status: VoiceQuickAddStatus.permissionDenied));
      }
    }
  }

  Future<void> stopListening() async {
    try {
      await _speech.stop();
    } catch (_) {}
    if (isClosed) return;
    if (state.transcript.trim().isNotEmpty) {
      parseTranscript(state.transcript);
    } else {
      emit(state.copyWith(status: VoiceQuickAddStatus.idle));
    }
  }

  void parseTranscript(String text) {
    final cleaned = text.trim();
    if (cleaned.isEmpty) {
      emit(state.copyWith(status: VoiceQuickAddStatus.idle, transcript: ''));
      return;
    }

    final gState = _geeby.state;
    final parsed = _voiceParser.parsePhrase(
      transcript: cleaned,
      userAccounts: gState.userAccounts,
      learnedRules: gState.merchantRules,
    );

    final hash = computeDeduplicationHash(
      timestamp: parsed.timestamp,
      amount: parsed.amount,
      currency: parsed.currency,
      direction: parsed.direction.index,
      merchantOrRecipient: parsed.merchantOrRecipient,
      sourceName: parsed.sourceName,
    );

    final isDup = _checkDuplicateAgainstRecent(
      hash: hash,
      amount: parsed.amount,
      direction: parsed.direction.index,
      timestamp: parsed.timestamp,
    );

    emit(state.copyWith(
      status: VoiceQuickAddStatus.parsed,
      transcript: cleaned,
      draft: VoiceDraft(
        amount: parsed.amount,
        currency: parsed.currency,
        direction: parsed.direction,
        sourceName: parsed.sourceName,
        categoryId: parsed.suggestedCategoryId ?? 'other',
        merchant: parsed.merchantOrRecipient ?? '',
        rawTranscript: cleaned,
        confidence: parsed.confidence,
        deduplicationHash: hash,
        isDuplicate: isDup,
      ),
      clearError: true,
    ));
  }

  bool _checkDuplicateAgainstRecent({
    required String hash,
    required double amount,
    required int direction,
    required DateTime timestamp,
  }) {
    if (amount <= 0) return false;
    for (final tx in _geeby.state.transactions.take(40)) {
      if (tx.deduplicationHash == hash) return true;
      final diff = timestamp.difference(tx.timestamp).abs();
      if (tx.amount == amount &&
          tx.direction == direction &&
          diff <= const Duration(minutes: 5)) {
        return true;
      }
    }
    return false;
  }

  void updateDraft({
    double? amount,
    TransactionDirection? direction,
    String? sourceName,
    String? categoryId,
    String? merchant,
  }) {
    final current = state.draft;
    if (current == null) return;
    final nextAmount = amount ?? current.amount;
    final nextDir = direction ?? current.direction;
    final nextSource = sourceName ?? current.sourceName;
    final nextMerchant = merchant ?? current.merchant;
    final nextCat = nextDir == TransactionDirection.income
        ? 'income'
        : nextDir == TransactionDirection.selfTransfer
            ? 'self_transfer'
            : (categoryId ?? current.categoryId);

    final hash = computeDeduplicationHash(
      timestamp: DateTime.now(),
      amount: nextAmount,
      currency: current.currency,
      direction: nextDir.index,
      merchantOrRecipient: nextMerchant.isEmpty ? null : nextMerchant,
      sourceName: nextSource,
    );

    emit(state.copyWith(
      draft: current.copyWith(
        amount: nextAmount,
        direction: nextDir,
        sourceName: nextSource,
        categoryId: nextCat,
        merchant: nextMerchant,
        deduplicationHash: hash,
      ),
    ));
  }

  Future<bool> confirmAndSave() async {
    final draft = state.draft;
    if (draft == null || draft.amount <= 0) return false;

    await _geeby.addManualTransaction(
      amount: draft.amount,
      direction: draft.direction,
      categoryId: draft.categoryId,
      sourceName: draft.sourceName,
      merchant: draft.merchant.trim().isEmpty ? null : draft.merchant.trim(),
      note: '🎙 ${draft.rawTranscript}',
    );
    await _geeby.syncHomeWidget();
    emit(state.copyWith(saved: true));
    return true;
  }

  @override
  Future<void> close() async {
    try {
      await _speech.cancel();
    } catch (_) {}
    return super.close();
  }
}
