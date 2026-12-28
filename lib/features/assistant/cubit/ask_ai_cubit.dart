import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import 'package:geeby/core/services/ai/financial_context_builder.dart';
import 'package:geeby/core/services/parser/arabic_normalizer.dart';
import 'package:geeby/core/services/parser/voice_phrase_parser.dart';
import 'package:geeby/app/cubit/geeby_cubit.dart';
import 'package:geeby/features/assistant/cubit/ask_ai_state.dart';

/// Optional interface for connecting an external LLM narrative provider
/// (receives ONLY structured, non-raw-SMS JSON from [FinancialContextSnapshot]).
abstract class AiNarrativeProvider {
  Future<String?> narrate({
    required String question,
    required Map<String, dynamic> structuredContextJson,
    required bool isEnglish,
  });
}

class AskAiCubit extends Cubit<AskAiState> {
  AskAiCubit({
    required GeebyCubit geebyCubit,
    this.externalProvider,
  })  : _geeby = geebyCubit,
        _voiceParser = VoicePhraseParser(geebyCubit.parser),
        super(AskAiState(
          snapshot: FinancialContextBuilder.build(geebyCubit.state),
        ));

  final GeebyCubit _geeby;
  final VoicePhraseParser _voiceParser;
  final AiNarrativeProvider? externalProvider;

  static final _numFmt = NumberFormat('#,##0', 'en_US');
  static final _amountRegex = RegExp(r'(\d{1,3}(?:,\d{3})*|\d+)');

  String _fmt(double amount, bool isEn, bool hidden) {
    if (hidden) return '••••';
    final s = _numFmt.format(amount);
    return isEn ? 'EGP $s' : '$s ج.م';
  }

  Future<void> askQuestion(String rawQuestion) async {
    final question = rawQuestion.trim();
    if (question.isEmpty) return;

    final isEn = _geeby.state.localeCode == 'en';
    final snap = FinancialContextBuilder.build(_geeby.state);
    final now = DateTime.now();

    final userMsg = AssistantChatMessage(
      id: 'u_${now.microsecondsSinceEpoch}',
      isUser: true,
      text: question,
      timestamp: now,
    );

    emit(state.copyWith(
      messages: [...state.messages, userMsg],
      isThinking: true,
      snapshot: snap,
    ));

    // Brief natural beat so the 3-dot Cairo Paper typing indicator animates smoothly
    await Future<void>.delayed(const Duration(milliseconds: 260));
    if (isClosed) return;

    // Check if user is asking to log/add a transaction (always requires explicit confirmation!)
    final action = _detectAddAction(question);
    if (action != null) {
      final replyText = isEn
          ? 'I prepared this entry for you. Tap Confirm below to save it to your ledger:'
          : 'جهزتلك المعاملة دي بناءً على كلامك. اضغط "تأكيد الحفظ" عشان نضيفها لسجل الشهر:';
      final aiMsg = AssistantChatMessage(
        id: 'a_${DateTime.now().microsecondsSinceEpoch}',
        isUser: false,
        text: replyText,
        timestamp: DateTime.now(),
        pendingAction: action,
      );
      emit(state.copyWith(
        messages: [...state.messages, aiMsg],
        isThinking: false,
      ));
      return;
    }

    // Try optional external narrative provider (passes ONLY structured JSON, never raw SMS)
    String? answer;
    if (externalProvider != null) {
      try {
        answer = await externalProvider!.narrate(
          question: question,
          structuredContextJson: snap.toStructuredJson(),
          isEnglish: isEn,
        );
      } catch (_) {
        answer = null;
      }
    }

    // Rock-solid local grounded engine (100% offline, exact math from FinancialContextSnapshot)
    answer ??= _answerLocally(question: question, snap: snap, isEn: isEn);

    final aiMsg = AssistantChatMessage(
      id: 'a_${DateTime.now().microsecondsSinceEpoch}',
      isUser: false,
      text: answer,
      timestamp: DateTime.now(),
    );
    emit(state.copyWith(
      messages: [...state.messages, aiMsg],
      isThinking: false,
    ));
  }

  PendingAssistantAction? _detectAddAction(String raw) {
    final norm = ArabicNormalizer.normalize(raw).toLowerCase();
    final isAddIntent = norm.startsWith('سجل') ||
        norm.startsWith('اضف') ||
        norm.startsWith('ضيف') ||
        norm.startsWith('log ') ||
        norm.startsWith('add ');
    if (!isAddIntent) return null;

    final parsed = _voiceParser.parsePhrase(
      transcript: raw,
      userAccounts: _geeby.state.userAccounts,
      learnedRules: _geeby.state.merchantRules,
    );
    if (parsed.amount <= 0) return null;

    return PendingAssistantAction(
      id: 'act_${DateTime.now().microsecondsSinceEpoch}',
      amount: parsed.amount,
      currency: parsed.currency,
      direction: parsed.direction,
      categoryId: parsed.suggestedCategoryId ?? 'other',
      sourceName: parsed.sourceName,
      merchant: parsed.merchantOrRecipient ?? parsed.sourceName,
      rawNote: raw,
    );
  }

  Future<void> confirmPendingAction(String messageId) async {
    final idx = state.messages.indexWhere((m) => m.id == messageId);
    if (idx < 0) return;
    final action = state.messages[idx].pendingAction;
    if (action == null || action.confirmed || action.dismissed) return;

    await _geeby.addManualTransaction(
      amount: action.amount,
      direction: action.direction,
      categoryId: action.categoryId,
      sourceName: action.sourceName,
      merchant: action.merchant,
      note: action.rawNote,
    );
    await _geeby.syncHomeWidget();

    final updated = List<AssistantChatMessage>.from(state.messages);
    updated[idx] = updated[idx].copyWith(
      pendingAction: action.copyWith(confirmed: true),
    );
    emit(state.copyWith(
      messages: updated,
      snapshot: FinancialContextBuilder.build(_geeby.state),
    ));
  }

  void dismissPendingAction(String messageId) {
    final idx = state.messages.indexWhere((m) => m.id == messageId);
    if (idx < 0) return;
    final action = state.messages[idx].pendingAction;
    if (action == null) return;

    final updated = List<AssistantChatMessage>.from(state.messages);
    updated[idx] = updated[idx].copyWith(
      pendingAction: action.copyWith(dismissed: true),
    );
    emit(state.copyWith(messages: updated));
  }

  String _answerLocally({
    required String question,
    required FinancialContextSnapshot snap,
    required bool isEn,
  }) {
    final norm = ArabicNormalizer.normalize(question).toLowerCase();
    final h = snap.privacyHidden;

    // 1. Can I afford / buy X today? ("أقدر أشتري حاجة بـ 500 النهارده؟")
    if (norm.contains('اشتري') ||
        norm.contains('اقدر') ||
        norm.contains('النهارده') ||
        norm.contains('afford') ||
        norm.contains('buy') ||
        norm.contains('today')) {
      final match = _amountRegex.firstMatch(norm);
      final target = match != null
          ? (double.tryParse(match.group(1)!.replaceAll(',', '')) ?? 0.0)
          : 0.0;

      if (target > 0) {
        final fitsToday = target <= snap.safeToSpendTodayEgp;
        final fitsMonth = target <= snap.freeToSpendEgp;
        final afterToday = (snap.safeToSpendTodayEgp - target).clamp(0.0, 99999999.0);
        if (isEn) {
          if (fitsToday) {
            return 'Yes, you can comfortably spend ${_fmt(target, true, h)} today. Your daily safe allowance is ${_fmt(snap.safeToSpendTodayEgp, true, h)}, leaving ${_fmt(afterToday, true, h)} for the rest of today (${snap.daysRemaining} days left in cycle).';
          }
          if (fitsMonth) {
            return 'It exceeds today\'s safe allowance (${_fmt(snap.safeToSpendTodayEgp, true, h)}), though it still fits your remaining free budget (${_fmt(snap.freeToSpendEgp, true, h)}). Buying it will tighten your daily allowance for the remaining ${snap.daysRemaining} days.';
          }
          return 'Not recommended right now. ${_fmt(target, true, h)} exceeds both today\'s allowance (${_fmt(snap.safeToSpendTodayEgp, true, h)}) and your remaining free budget (${_fmt(snap.freeToSpendEgp, true, h)}).';
        } else {
          if (fitsToday) {
            return 'أيوه تقدر تشتري بـ ${_fmt(target, false, h)} النهارده بأمان. المتاح تصرفه النهارده ${_fmt(snap.safeToSpendTodayEgp, false, h)}، وهيتبقى معاك ${_fmt(afterToday, false, h)} لباقي اليوم (متبقي ${snap.daysRemaining} يوم في الدورة).';
          }
          if (fitsMonth) {
            return 'المبلغ ده أعلى من المتاح للنهارده (${_fmt(snap.safeToSpendTodayEgp, false, h)})، لكنه لسه ضمن الحر للصرف في الشهر (${_fmt(snap.freeToSpendEgp, false, h)}). لو اشتريته دلوقتي هتقّل حصتك اليومية في الـ ${snap.daysRemaining} يوم الجايين.';
          }
          return 'الأفضل تأجلها دلوقتي. ${_fmt(target, false, h)} أعلى من المتاح للنهارده (${_fmt(snap.safeToSpendTodayEgp, false, h)}) وأعلى من الحر للصرف المتبقي في الشهر (${_fmt(snap.freeToSpendEgp, false, h)}).';
        }
      }
      return isEn
          ? 'Your safe-to-spend allowance today is ${_fmt(snap.safeToSpendTodayEgp, true, h)} (out of ${_fmt(snap.dailyAllowanceEgp, true, h)} daily share, spent ${_fmt(snap.todayExpensesEgp, true, h)} today), with ${snap.daysRemaining} days left.'
          : 'المتاح تصرفه النهارده هو ${_fmt(snap.safeToSpendTodayEgp, false, h)} (حصة اليوم ${_fmt(snap.dailyAllowanceEgp, false, h)} وصرفت النهارده ${_fmt(snap.todayExpensesEgp, false, h)})، ومتبقي ${snap.daysRemaining} يوم في الشهر.';
    }

    // 2. Compare this month vs last month ("قارن بين الشهر ده واللي فات")
    if (norm.contains('قارن') ||
        norm.contains('اللي فات') ||
        norm.contains('السابق') ||
        norm.contains('compare') ||
        norm.contains('last month')) {
      final delta = snap.periodDeltaPct;
      if (snap.previousCycleExpensesEgp <= 0 || delta == null) {
        return isEn
            ? 'This cycle you spent ${_fmt(snap.actualExpensesEgp, true, h)} so far. There are no recorded expenses in the previous cycle to compare against yet.'
            : 'صرفت في الدورة الحالية ${_fmt(snap.actualExpensesEgp, false, h)} حتى الآن، ومفيش مصروفات مسجلة في الشهر اللي فات للمقارنة بيها لسه.';
      }
      final diff = (snap.actualExpensesEgp - snap.previousCycleExpensesEgp).abs();
      if (isEn) {
        return delta <= 0
            ? 'Great pace! You spent ${_fmt(snap.actualExpensesEgp, true, h)} this cycle vs ${_fmt(snap.previousCycleExpensesEgp, true, h)} last cycle — down ${delta.abs().toStringAsFixed(0)}% (${_fmt(diff, true, h)} saved).'
            : 'Spending is up ${delta.toStringAsFixed(0)}% vs last cycle: ${_fmt(snap.actualExpensesEgp, true, h)} now compared to ${_fmt(snap.previousCycleExpensesEgp, true, h)} last cycle (+${_fmt(diff, true, h)}).';
      }
      return delta <= 0
          ? 'أداء ممتاز! صرفت الشهر ده ${_fmt(snap.actualExpensesEgp, false, h)} مقارنة بـ ${_fmt(snap.previousCycleExpensesEgp, false, h)} الشهر اللي فات، يعني أقل بـ ${delta.abs().toStringAsFixed(0)}% (وفّرت ${_fmt(diff, false, h)}).'
          : 'صرفك الشهر ده أعلى بـ ${delta.toStringAsFixed(0)}% من الشهر اللي فات: صرفت ${_fmt(snap.actualExpensesEgp, false, h)} مقابل ${_fmt(snap.previousCycleExpensesEgp, false, h)} (زيادة ${_fmt(diff, false, h)}).';
    }

    // 3. Upcoming installments & savings circles ("إيه الأقساط والجمعيات الجاية؟")
    if (norm.contains('اقساط') ||
        norm.contains('قسط') ||
        norm.contains('جمعيات') ||
        norm.contains('جمعيه') ||
        norm.contains('فواتير') ||
        norm.contains('bill') ||
        norm.contains('installment') ||
        norm.contains('gam3eya')) {
      final bills = snap.upcomingCommitments;
      final circles = snap.activeSavingsCircles;
      if (bills.isEmpty && circles.isEmpty) {
        return isEn
            ? 'You have no unpaid bills, installments, or active savings circles right now.'
            : 'مفيش أقساط غير مسددة أو جمعيات نشطة مسجلة حالياً.';
      }
      final buf = StringBuffer();
      if (bills.isNotEmpty) {
        final totalBills = bills.fold<double>(0, (s, b) => s + b.amountEgp);
        buf.writeln(isEn
            ? 'Upcoming bills & installments (${bills.length}, total ${_fmt(totalBills, true, h)}):'
            : 'الأقساط والفواتير الجاية (${bills.length} بإجمالي ${_fmt(totalBills, false, h)}):');
        for (final b in bills.take(4)) {
          buf.writeln(isEn
              ? '• ${b.title}: ${_fmt(b.amountEgp, true, h)} (Day ${b.dueDay})'
              : '• ${b.title}: ${_fmt(b.amountEgp, false, h)} (يوم ${b.dueDay})');
        }
      }
      if (circles.isNotEmpty) {
        if (buf.isNotEmpty) buf.writeln();
        buf.writeln(isEn ? 'Savings & Gam3eya:' : 'الجمعيات وأهداف التوفير:');
        for (final c in circles.take(3)) {
          buf.writeln(isEn
              ? '• ${c.title}: ${c.progressPct?.toStringAsFixed(0) ?? '0'}% done (${_fmt(c.amountEgp, true, h)} left)'
              : '• ${c.title}: منجز ${c.progressPct?.toStringAsFixed(0) ?? '0'}% (متبقي ${_fmt(c.amountEgp, false, h)})');
        }
      }
      return buf.toString().trim();
    }

    // 4. Default / "Where did my money go this month?" ("فلوسي راحت فين الشهر ده؟")
    if (snap.actualExpensesEgp <= 0) {
      return isEn
          ? 'No confirmed expenses logged in this cycle yet. Your full ${_fmt(snap.monthlyBudgetEgp, true, h)} budget is available (${_fmt(snap.safeToSpendTodayEgp, true, h)}/day).'
          : 'لسه مفيش مصروفات مؤكدة في الدورة الحالية. ميزانيتك كاملة متاحة (${_fmt(snap.monthlyBudgetEgp, false, h)}) والمتاح للنهارده ${_fmt(snap.safeToSpendTodayEgp, false, h)}.';
    }

    final buf = StringBuffer();
    buf.writeln(isEn
        ? 'This cycle you spent ${_fmt(snap.actualExpensesEgp, true, h)} out of ${_fmt(snap.monthlyBudgetEgp, true, h)} (${_fmt(snap.remainingBudgetEgp, true, h)} left, ${snap.daysRemaining} days remaining).'
        : 'صرفت الشهر ده ${_fmt(snap.actualExpensesEgp, false, h)} من ميزانية ${_fmt(snap.monthlyBudgetEgp, false, h)} (متبقي ${_fmt(snap.remainingBudgetEgp, false, h)} خلال ${snap.daysRemaining} يوم).');

    if (snap.topCategories.isNotEmpty) {
      buf.writeln(isEn ? '\nTop spending categories:' : '\nأكتر الفئات اللي صرفت فيها:');
      for (final c in snap.topCategories.take(3)) {
        buf.writeln(
          '• ${isEn ? c.nameEn : c.nameAr}: ${_fmt(c.amountEgp, isEn, h)} (${c.sharePct.toStringAsFixed(0)}%)',
        );
      }
    }
    if (snap.selfTransfersEgp > 0) {
      buf.writeln(isEn
          ? '\nExcluded self-transfers: ${_fmt(snap.selfTransfersEgp, true, h)}.'
          : '\nالتحويلات الداخلية المفصولة: ${_fmt(snap.selfTransfersEgp, false, h)}.');
    }
    if (snap.needsReviewCount > 0) {
      buf.writeln(isEn
          ? 'Note: ${snap.needsReviewCount} transaction(s) still need review.'
          : 'ملحوظة: فيه ${snap.needsReviewCount} معاملة لسه محتاجة مراجعة.');
    }
    return buf.toString().trim();
  }
}
