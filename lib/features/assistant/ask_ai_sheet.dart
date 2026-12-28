import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:geeby/core/l10n/geeby_strings.dart';
import 'package:geeby/core/theme/geeby_theme.dart';
import 'package:geeby/core/widgets/calm_animated_widgets.dart';
import 'package:geeby/core/widgets/geeby_animated_scenes.dart';
import 'package:geeby/core/widgets/ios_selection_widgets.dart';
import 'package:geeby/core/widgets/liquid_glass_widgets.dart';
import 'package:geeby/app/cubit/geeby_cubit.dart';
import 'package:geeby/features/assistant/cubit/ask_ai_cubit.dart';
import 'package:geeby/features/assistant/cubit/ask_ai_state.dart';

class AskAiSheet extends StatefulWidget {
  const AskAiSheet({super.key});

  @override
  State<AskAiSheet> createState() => _AskAiSheetState();
}

class _AskAiSheetState extends State<AskAiSheet> {
  final _inputCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();

  static const _quickCardsAr = [
    (
      icon: CupertinoIcons.chart_pie_fill,
      title: 'فلوسي راحت فين؟',
      prompt: 'فلوسي راحت فين الشهر ده؟',
    ),
    (
      icon: CupertinoIcons.bag_fill,
      title: 'أشتري بـ 500 اليوم؟',
      prompt: 'أقدر أشتري حاجة بـ 500 النهارده؟',
    ),
    (
      icon: CupertinoIcons.arrow_up_arrow_down,
      title: 'مقارنة الشهرين',
      prompt: 'قارن بين الشهر ده واللي فات',
    ),
    (
      icon: CupertinoIcons.calendar_today,
      title: 'الأقساط والجمعيات',
      prompt: 'إيه الأقساط والجمعيات الجاية؟',
    ),
  ];

  static const _quickCardsEn = [
    (
      icon: CupertinoIcons.chart_pie_fill,
      title: 'Where did it go?',
      prompt: 'Where did my money go this month?',
    ),
    (
      icon: CupertinoIcons.bag_fill,
      title: 'Afford 500 today?',
      prompt: 'Can I afford to spend 500 today?',
    ),
    (
      icon: CupertinoIcons.arrow_up_arrow_down,
      title: 'Compare months',
      prompt: 'Compare this month vs last month',
    ),
    (
      icon: CupertinoIcons.calendar_today,
      title: 'Upcoming bills',
      prompt: 'What bills & Gam3eya are coming up?',
    ),
  ];

  @override
  void dispose() {
    _inputCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent + 140,
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final en = GeebyStrings.of(context).isEnglish;
    final cards = en ? _quickCardsEn : _quickCardsAr;
    final palette = GeebyColors.chartPalette(isDark);
    final tints = GeebyColors.chartTintPalette(isDark);

    return BlocProvider(
      create: (ctx) => AskAiCubit(geebyCubit: ctx.read<GeebyCubit>()),
      child: BlocConsumer<AskAiCubit, AskAiState>(
        listener: (_, _) => _scrollToBottom(),
        builder: (context, state) {
          final cubit = context.read<AskAiCubit>();
          final snap = state.snapshot;

          return LiquidGlassSheetContainer(
            title: en ? 'Ask About Your Money' : 'اسأل عن فلوسك',
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Live Grounded Financial Pulse Strip ──
                if (snap != null)
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: GeebyColors.sageTint(isDark),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: GeebyColors.sage(isDark)
                                  .withValues(alpha: 0.24),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                en ? 'Safe Today' : 'المتاح النهارده',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  color: GeebyColors.sage(isDark),
                                ),
                              ),
                              const SizedBox(height: 3),
                              AnimatedAmountText(
                                amount: snap.safeToSpendTodayEgp,
                                blurred: snap.privacyHidden,
                                style: GeebyTypography.mono(
                                  size: 13.5,
                                  weight: FontWeight.w700,
                                  color: GeebyColors.ink(isDark),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: GeebyColors.terraTint(isDark),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: GeebyColors.terra(isDark)
                                  .withValues(alpha: 0.24),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                en
                                    ? 'Cycle Left • ${snap.daysRemaining}d'
                                    : 'متبقي • ${snap.daysRemaining} يوم',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  color: GeebyColors.terra(isDark),
                                ),
                              ),
                              const SizedBox(height: 3),
                              AnimatedAmountText(
                                amount: snap.remainingBudgetEgp,
                                blurred: snap.privacyHidden,
                                style: GeebyTypography.mono(
                                  size: 13.5,
                                  weight: FontWeight.w700,
                                  color: GeebyColors.ink(isDark),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ).animate().fadeIn(duration: 280.ms).slideY(begin: 0.04),
                const SizedBox(height: 12),

                // ── Empty Expressive 2x2 Prompt Grid OR Animated Chat Thread ──
                if (state.messages.isEmpty) ...[
                  Text(
                    en ? 'QUICK QUESTIONS' : 'أسئلة سريعة عن دفترك',
                    style: GeebyTypography.sectionLabel(isDark, isEnglish: en),
                  ),
                  const SizedBox(height: 8),
                  LayoutBuilder(
                    builder: (context, box) {
                      final w = (box.maxWidth - 8) / 2;
                      return Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: List.generate(cards.length, (i) {
                          final c = cards[i];
                          return GestureDetector(
                            onTap: () {
                              HapticFeedback.selectionClick();
                              cubit.askQuestion(c.prompt);
                            },
                            child: Container(
                              width: w,
                              padding: const EdgeInsets.all(13),
                              decoration: BoxDecoration(
                                color: GeebyColors.bg(isDark),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: GeebyColors.border(isDark),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    width: 32,
                                    height: 32,
                                    decoration: BoxDecoration(
                                      color: tints[i % tints.length],
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Icon(
                                      c.icon,
                                      size: 16,
                                      color: palette[i % palette.length],
                                    ),
                                  ),
                                  const SizedBox(height: 9),
                                  Text(
                                    c.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: GeebyColors.ink(isDark),
                                    ),
                                  ),
                                ],
                              ),
                            )
                                .animate()
                                .fadeIn(delay: (50 * i).ms, duration: 280.ms)
                                .slideY(begin: 0.06),
                          );
                        }),
                      );
                    },
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        CupertinoIcons.lock_shield_fill,
                        size: 13,
                        color: GeebyColors.muted(isDark),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        en
                            ? '100% local exact math • No raw SMS shared'
                            : 'حسابات دقيقة 100% محلياً • بدون مشاركة رسائل',
                        style: TextStyle(
                          fontSize: 11,
                          color: GeebyColors.muted(isDark),
                        ),
                      ),
                    ],
                  ),
                ] else ...[
                  // Quick follow-up chips strip
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    child: Row(
                      children: cards.map((c) {
                        return Padding(
                          padding: const EdgeInsetsDirectional.only(end: 6),
                          child: GeebyPillChip(
                            label: c.title,
                            selected: false,
                            onTap: () => cubit.askQuestion(c.prompt),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: 170,
                      maxHeight: 330,
                    ),
                    child: ListView.separated(
                      controller: _scrollCtrl,
                      shrinkWrap: true,
                      physics: const BouncingScrollPhysics(),
                      itemCount:
                          state.messages.length + (state.isThinking ? 1 : 0),
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, idx) {
                        if (idx >= state.messages.length) {
                          return _TypingIndicatorBubble(isDark: isDark);
                        }
                        final msg = state.messages[idx];
                        return _ChatBubble(
                          message: msg,
                          isDark: isDark,
                          en: en,
                          onConfirmAction: () {
                            HapticFeedback.mediumImpact();
                            GeebyCelebrationOverlay.show(context);
                            cubit.confirmPendingAction(msg.id);
                          },
                          onDismissAction: () =>
                              cubit.dismissPendingAction(msg.id),
                        )
                            .animate()
                            .fadeIn(duration: 240.ms)
                            .slideY(begin: 0.08, curve: Curves.easeOutCubic);
                      },
                    ),
                  ),
                ],
                const SizedBox(height: 12),

                // ── Input Composer ──
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _inputCtrl,
                        textInputAction: TextInputAction.send,
                        onSubmitted: (val) {
                          if (val.trim().isEmpty) return;
                          cubit.askQuestion(val);
                          _inputCtrl.clear();
                        },
                        decoration: InputDecoration(
                          hintText: en
                              ? 'Ask or say "Add 150 lunch"...'
                              : 'اسأل أو اكتب "سجل 150 غدا"...',
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: () {
                        final txt = _inputCtrl.text.trim();
                        if (txt.isEmpty) return;
                        HapticFeedback.lightImpact();
                        cubit.askQuestion(txt);
                        _inputCtrl.clear();
                      },
                      child: Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: GeebyColors.ink(isDark),
                        ),
                        child: Icon(
                          CupertinoIcons.arrow_up,
                          size: 19,
                          color: isDark
                              ? GeebyColors.darkBg
                              : GeebyColors.lightCard,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _TypingIndicatorBubble extends StatefulWidget {
  const _TypingIndicatorBubble({required this.isDark});

  final bool isDark;

  @override
  State<_TypingIndicatorBubble> createState() => _TypingIndicatorBubbleState();
}

class _TypingIndicatorBubbleState extends State<_TypingIndicatorBubble>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final terra = GeebyColors.terra(widget.isDark);
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: GeebyColors.bg(widget.isDark),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: GeebyColors.border(widget.isDark)),
        ),
        child: AnimatedBuilder(
          animation: _ctrl,
          builder: (_, _) => Row(
            mainAxisSize: MainAxisSize.min,
            children: List.generate(3, (i) {
              final dy = math.sin((_ctrl.value * math.pi * 2) - i * 0.9) * 3.0;
              return Transform.translate(
                offset: Offset(0, dy),
                child: Container(
                  width: 6.5,
                  height: 6.5,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: terra.withValues(alpha: 0.75),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

class _ChatBubble extends StatelessWidget {
  const _ChatBubble({
    required this.message,
    required this.isDark,
    required this.en,
    required this.onConfirmAction,
    required this.onDismissAction,
  });

  final AssistantChatMessage message;
  final bool isDark;
  final bool en;
  final VoidCallback onConfirmAction;
  final VoidCallback onDismissAction;

  @override
  Widget build(BuildContext context) {
    final isUser = message.isUser;
    final action = message.pendingAction;

    return Row(
      mainAxisAlignment:
          isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        if (!isUser) ...[
          Container(
            width: 26,
            height: 26,
            margin: const EdgeInsetsDirectional.only(end: 7),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: GeebyColors.terraTint(isDark),
              border: Border.all(
                color: GeebyColors.terra(isDark).withValues(alpha: 0.30),
              ),
            ),
            child: Icon(
              CupertinoIcons.chart_bar_alt_fill,
              size: 13,
              color: GeebyColors.terra(isDark),
            ),
          ),
        ],
        Flexible(
          child: Container(
            constraints: const BoxConstraints(maxWidth: 295),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            decoration: BoxDecoration(
              color:
                  isUser ? GeebyColors.terra(isDark) : GeebyColors.bg(isDark),
              borderRadius: BorderRadius.circular(18),
              border: isUser
                  ? null
                  : Border.all(color: GeebyColors.border(isDark)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  message.text,
                  style: TextStyle(
                    fontSize: 13.5,
                    height: 1.48,
                    fontWeight: isUser ? FontWeight.w600 : FontWeight.w500,
                    color: isUser
                        ? (isDark ? GeebyColors.darkBg : Colors.white)
                        : GeebyColors.ink(isDark),
                  ),
                ),
                if (action != null) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(11),
                    decoration: BoxDecoration(
                      color: GeebyColors.card(isDark),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: GeebyColors.terra(isDark).withValues(alpha: 0.30),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Flexible(
                              child: Text(
                                action.merchant,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: GeebyColors.ink(isDark),
                                ),
                              ),
                            ),
                            Text(
                              formatMoney(
                                action.amount,
                                currency: action.currency,
                                isEnglish: en,
                              ),
                              style: GeebyTypography.mono(
                                size: 12.5,
                                weight: FontWeight.w700,
                                color: GeebyColors.terra(isDark),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        if (action.confirmed)
                          Text(
                            en ? 'Saved to ledger ✓' : 'تم الحفظ في السجل ✓',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: GeebyColors.sage(isDark),
                            ),
                          )
                        else if (action.dismissed)
                          Text(
                            en ? 'Cancelled' : 'تم الإلغاء',
                            style: TextStyle(
                              fontSize: 12,
                              color: GeebyColors.muted(isDark),
                            ),
                          )
                        else
                          Row(
                            children: [
                              Expanded(
                                child: GestureDetector(
                                  onTap: onConfirmAction,
                                  child: Container(
                                    height: 34,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: GeebyColors.ink(isDark),
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      en ? 'Confirm Save' : 'تأكيد الحفظ',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: isDark
                                            ? GeebyColors.darkBg
                                            : GeebyColors.lightCard,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              GestureDetector(
                                onTap: onDismissAction,
                                child: Container(
                                  height: 34,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                  ),
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: GeebyColors.bg(isDark),
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(
                                      color: GeebyColors.border(isDark),
                                    ),
                                  ),
                                  child: Text(
                                    en ? 'Cancel' : 'إلغاء',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: GeebyColors.muted(isDark),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}
