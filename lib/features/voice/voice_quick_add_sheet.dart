import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:geeby/core/constants/categories_catalog.dart';
import 'package:geeby/core/l10n/geeby_strings.dart';
import 'package:geeby/core/services/parser/arabic_normalizer.dart';
import 'package:geeby/core/services/parser/parsed_transaction.dart';
import 'package:geeby/core/theme/geeby_theme.dart';
import 'package:geeby/core/widgets/calm_animated_widgets.dart';
import 'package:geeby/core/widgets/geeby_animated_scenes.dart';
import 'package:geeby/core/widgets/ios_selection_widgets.dart';
import 'package:geeby/core/widgets/liquid_glass_widgets.dart';
import 'package:geeby/app/cubit/geeby_cubit.dart';
import 'package:geeby/features/voice/cubit/voice_quick_add_cubit.dart';
import 'package:geeby/features/voice/cubit/voice_quick_add_state.dart';

part 'widgets/voice_widgets.dart';

class VoiceQuickAddSheet extends StatefulWidget {
  const VoiceQuickAddSheet({
    super.key,
    this.onFallbackToPaste,
  });

  final VoidCallback? onFallbackToPaste;

  @override
  State<VoiceQuickAddSheet> createState() => _VoiceQuickAddSheetState();
}

class _VoiceQuickAddSheetState extends State<VoiceQuickAddSheet>
    with SingleTickerProviderStateMixin {
  late final AnimationController _waveCtrl;
  final _amountCtrl = TextEditingController();
  final _merchantCtrl = TextEditingController();
  String _lastSyncedTranscript = '';

  static const _sources = ['كاش', 'InstaPay', 'كارت بنك', 'محفظة'];

  static const _samplePhrasesAr = [
    (icon: CupertinoIcons.cart_fill, text: 'غدا 150 جنيه'),
    (icon: CupertinoIcons.bolt_fill, text: 'تحويل انستا باي 500 للكهرباء'),
    (icon: CupertinoIcons.device_phone_portrait, text: 'شحن 50'),
    (icon: CupertinoIcons.flame_fill, text: 'coffee 85'),
  ];

  static const _samplePhrasesEn = [
    (icon: CupertinoIcons.flame_fill, text: 'coffee 85'),
    (icon: CupertinoIcons.cart_fill, text: 'lunch 150 EGP'),
    (icon: CupertinoIcons.bolt_fill, text: 'InstaPay 500 electricity'),
    (icon: CupertinoIcons.car_fill, text: 'uber 95'),
  ];

  @override
  void initState() {
    super.initState();
    _waveCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat();
  }

  @override
  void dispose() {
    _waveCtrl.dispose();
    _amountCtrl.dispose();
    _merchantCtrl.dispose();
    super.dispose();
  }

  void _syncControllers(VoiceDraft draft) {
    if (_lastSyncedTranscript == draft.rawTranscript) return;
    _lastSyncedTranscript = draft.rawTranscript;
    _amountCtrl.text = draft.amount > 0 ? draft.amount.toStringAsFixed(0) : '';
    _merchantCtrl.text = draft.merchant;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final en = GeebyStrings.of(context).isEnglish;
    final privacyBlurred =
        context.watch<GeebyCubit>().state.privacyBlurEnabled;

    return BlocProvider(
      create: (ctx) => VoiceQuickAddCubit(
        geebyCubit: ctx.read<GeebyCubit>(),
        initialLocaleId: en ? 'en_US' : 'ar_EG',
      ),
      child: BlocConsumer<VoiceQuickAddCubit, VoiceQuickAddState>(
        listener: (context, state) {
          if (state.draft != null) {
            _syncControllers(state.draft!);
          }
          if (state.saved && mounted) {
            GeebyCelebrationOverlay.show(context);
            Navigator.pop(context);
          }
        },
        builder: (context, state) {
          final cubit = context.read<VoiceQuickAddCubit>();
          final terra = GeebyColors.terra(isDark);
          final samples = en ? _samplePhrasesEn : _samplePhrasesAr;

          return LiquidGlassSheetContainer(
            title: en ? 'Voice Quick Add' : 'تسجيل مصروف بالصوت',
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Spoken Language Toggle
                GeebySlidingSegment<String>(
                  values: {
                    'ar_EG': en ? 'Arabic (Egypt)' : 'عربي (مصري)',
                    'en_US': 'English',
                  },
                  selected: state.localeId,
                  onChanged: cubit.setLocale,
                ),
                const SizedBox(height: 16),

                if (state.status == VoiceQuickAddStatus.permissionDenied)
                  _PermissionFallbackCard(
                    isDark: isDark,
                    en: en,
                    onFallback: () {
                      Navigator.pop(context);
                      widget.onFallbackToPaste?.call();
                    },
                  ).animate().fadeIn(duration: 280.ms).slideY(begin: 0.05)
                else ...[
                  // ── Animated Cairo Paper Sound Stage ──
                  AnimatedBuilder(
                    animation: _waveCtrl,
                    builder: (context, _) {
                      return Container(
                        width: double.infinity,
                        padding: const EdgeInsets.fromLTRB(16, 20, 16, 18),
                        decoration: BoxDecoration(
                          color: GeebyColors.bg(isDark),
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(
                            color: state.isListening
                                ? terra.withValues(alpha: 0.45)
                                : GeebyColors.border(isDark),
                            width: state.isListening ? 1.3 : 1.0,
                          ),
                        ),
                        child: Column(
                          children: [
                            // Ripple Rings + Central Tactile Mic Orb
                            SizedBox(
                              width: 146,
                              height: 122,
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  CustomPaint(
                                    size: const Size(146, 122),
                                    painter: _VoiceRipplePainter(
                                      phase: _waveCtrl.value,
                                      active: state.isListening,
                                      soundLevel: state.soundLevel,
                                      color: terra,
                                    ),
                                  ),
                                  _TactileMicOrb(
                                    listening: state.isListening,
                                    isDark: isDark,
                                    onTap: () {
                                      HapticFeedback.mediumImpact();
                                      if (state.isListening) {
                                        cubit.stopListening();
                                      } else {
                                        cubit.startListening();
                                      }
                                    },
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 10),

                            // Live 11-Bar Equalizer Waveform
                            SizedBox(
                              height: 24,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: List.generate(11, (i) {
                                  final centerDist = (i - 5).abs();
                                  final wave = math.sin(
                                    _waveCtrl.value * math.pi * 2 + i * 0.65,
                                  );
                                  final amp = state.isListening
                                      ? (0.35 +
                                          (state.soundLevel / 12.0) * 0.65)
                                      : 0.16;
                                  final h = (5.0 +
                                          (19.0 - centerDist * 2.1) *
                                              amp *
                                              (0.55 + 0.45 * wave.abs()))
                                      .clamp(4.0, 24.0);
                                  return Container(
                                    width: 3.5,
                                    height: h,
                                    margin: const EdgeInsets.symmetric(
                                      horizontal: 2.5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: state.isListening
                                          ? terra
                                          : GeebyColors.muted(isDark)
                                              .withValues(alpha: 0.35),
                                      borderRadius: BorderRadius.circular(99),
                                    ),
                                  );
                                }),
                              ),
                            ),
                            const SizedBox(height: 10),

                            // Status or Live Typewriter Transcript
                            AnimatedSwitcher(
                              duration: const Duration(milliseconds: 220),
                              child: state.transcript.isNotEmpty
                                  ? Container(
                                      key: const ValueKey('tx'),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 8,
                                      ),
                                      decoration: BoxDecoration(
                                        color: GeebyColors.card(isDark),
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                          color: GeebyColors.border(isDark),
                                        ),
                                      ),
                                      child: Text(
                                        '“${state.transcript}”',
                                        textAlign: TextAlign.center,
                                        style: GeebyTypography.serif(
                                          size: 16,
                                          weight: FontWeight.w600,
                                          color: GeebyColors.ink(isDark),
                                        ),
                                      ),
                                    )
                                  : Text(
                                      state.isListening
                                          ? (en
                                              ? 'Listening... tap stop when done'
                                              : 'بسمعك... اضغط إيقاف لما تخلص')
                                          : (en
                                              ? 'Tap mic and speak naturally'
                                              : 'اضغط المايك وقول صرفت إيه'),
                                      key: ValueKey(state.isListening),
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: state.isListening
                                            ? terra
                                            : GeebyColors.muted(isDark),
                                      ),
                                    ),
                            ),
                          ],
                        ),
                      );
                    },
                  ).animate().fadeIn(duration: 280.ms).slideY(begin: 0.04),

                  // Expressive 2x2 Spoken Example Cards when idle
                  if (state.draft == null && !state.isListening) ...[
                    const SizedBox(height: 16),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        en ? 'TRY A SPOKEN PHRASE' : 'جرّب جملة سريعة بضغطة',
                        style: GeebyTypography.sectionLabel(
                          isDark,
                          isEnglish: en,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    LayoutBuilder(
                      builder: (context, box) {
                        final w = (box.maxWidth - 8) / 2;
                        return Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: samples.map((s) {
                            return GestureDetector(
                              onTap: () {
                                HapticFeedback.selectionClick();
                                cubit.parseTranscript(s.text);
                              },
                              child: Container(
                                width: w,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 11,
                                ),
                                decoration: BoxDecoration(
                                  color: GeebyColors.bg(isDark),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: GeebyColors.border(isDark),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Icon(s.icon, size: 15, color: terra),
                                    const SizedBox(width: 7),
                                    Expanded(
                                      child: Text(
                                        s.text,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: GeebyColors.ink(isDark),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }).toList(),
                        );
                      },
                    ).animate().fadeIn(delay: 80.ms, duration: 300.ms),
                  ],

                  // Fast Animated Confirmation Receipt Card
                  if (state.draft != null) ...[
                    const SizedBox(height: 14),
                    _VoiceConfirmationCard(
                      draft: state.draft!,
                      amountCtrl: _amountCtrl,
                      merchantCtrl: _merchantCtrl,
                      sources: _sources,
                      privacyBlurred: privacyBlurred,
                      onUpdate: cubit.updateDraft,
                      onConfirm: cubit.confirmAndSave,
                    )
                        .animate()
                        .fadeIn(duration: 300.ms)
                        .slideY(begin: 0.07, curve: Curves.easeOutCubic),
                  ],
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

