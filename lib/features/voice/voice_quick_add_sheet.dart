import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/database/categories_catalog.dart';
import '../../core/l10n/geeby_strings.dart';
import '../../core/parser/arabic_normalizer.dart';
import '../../core/parser/parsed_transaction.dart';
import '../../core/theme/geeby_theme.dart';
import '../../core/widgets/calm_animated_widgets.dart';
import '../../core/widgets/geeby_animated_scenes.dart';
import '../../core/widgets/ios_selection_widgets.dart';
import '../../core/widgets/liquid_glass_widgets.dart';
import '../transactions/cubit/geeby_cubit.dart';
import 'cubit/voice_quick_add_cubit.dart';
import 'cubit/voice_quick_add_state.dart';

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

class _TactileMicOrb extends StatefulWidget {
  const _TactileMicOrb({
    required this.listening,
    required this.isDark,
    required this.onTap,
  });

  final bool listening;
  final bool isDark;
  final VoidCallback onTap;

  @override
  State<_TactileMicOrb> createState() => _TactileMicOrbState();
}

class _TactileMicOrbState extends State<_TactileMicOrb> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final terra = GeebyColors.terra(widget.isDark);
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? 0.90 : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOutCubic,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 240),
          width: widget.listening ? 78 : 72,
          height: widget.listening ? 78 : 72,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: widget.listening ? terra : GeebyColors.ink(widget.isDark),
            boxShadow: [
              BoxShadow(
                color: (widget.listening ? terra : GeebyColors.emeraldDeep)
                    .withValues(alpha: 0.28),
                blurRadius: widget.listening ? 20 : 12,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 180),
            child: Icon(
              widget.listening
                  ? CupertinoIcons.stop_fill
                  : CupertinoIcons.mic_fill,
              key: ValueKey(widget.listening),
              size: 28,
              color: widget.isDark ? GeebyColors.darkBg : Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}

class _VoiceRipplePainter extends CustomPainter {
  _VoiceRipplePainter({
    required this.phase,
    required this.active,
    required this.soundLevel,
    required this.color,
  });

  final double phase;
  final bool active;
  final double soundLevel;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final ringCount = active ? 3 : 1;
    final boost = active ? (soundLevel / 12.0) * 8.0 : 0.0;

    for (var i = 0; i < ringCount; i++) {
      final p = (phase + i / ringCount) % 1.0;
      final radius = 36.0 + p * (26.0 + boost);
      final alpha = active ? (1.0 - p) * 0.34 : (1.0 - p) * 0.14;
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = active ? 1.8 : 1.1
          ..color = color.withValues(alpha: alpha),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _VoiceRipplePainter old) =>
      old.phase != phase ||
      old.active != active ||
      old.soundLevel != soundLevel;
}

class _PermissionFallbackCard extends StatelessWidget {
  const _PermissionFallbackCard({
    required this.isDark,
    required this.en,
    required this.onFallback,
  });

  final bool isDark;
  final bool en;
  final VoidCallback onFallback;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: GeebyColors.amberTint(isDark),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: GeebyColors.amber(isDark).withValues(alpha: 0.35),
        ),
      ),
      child: Column(
        children: [
          Icon(
            CupertinoIcons.mic_slash_fill,
            size: 28,
            color: GeebyColors.amber(isDark),
          ),
          const SizedBox(height: 8),
          Text(
            en
                ? 'Microphone permission is needed for voice capture.'
                : 'محتاجين إذن الميكروفون لتسجيل المصاريف بالصوت.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: GeebyColors.ink(isDark),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            en
                ? 'Enable it in Settings or switch directly to Paste SMS.'
                : 'فعّله من إعدادات الجهاز أو استخدم "لصق رسالة" فوراً.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              color: GeebyColors.muted(isDark),
            ),
          ),
          const SizedBox(height: 14),
          GeebyPrimaryButton(
            label: en ? 'Switch to Paste SMS' : 'الانتقال إلى لصق رسالة',
            icon: CupertinoIcons.doc_on_clipboard_fill,
            onPressed: onFallback,
          ),
        ],
      ),
    );
  }
}

class _VoiceConfirmationCard extends StatelessWidget {
  const _VoiceConfirmationCard({
    required this.draft,
    required this.amountCtrl,
    required this.merchantCtrl,
    required this.sources,
    required this.privacyBlurred,
    required this.onUpdate,
    required this.onConfirm,
  });

  final VoiceDraft draft;
  final TextEditingController amountCtrl;
  final TextEditingController merchantCtrl;
  final List<String> sources;
  final bool privacyBlurred;
  final void Function({
    double? amount,
    TransactionDirection? direction,
    String? sourceName,
    String? categoryId,
    String? merchant,
  }) onUpdate;
  final Future<bool> Function() onConfirm;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final s = GeebyStrings.of(context);
    final en = s.isEnglish;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: GeebyColors.bg(isDark),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: GeebyColors.border(isDark)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                en ? 'READY TO LOG' : 'جاهز للتسجيل',
                style: GeebyTypography.sectionLabel(isDark, isEnglish: en),
              ),
              const Spacer(),
              if (draft.isDuplicate)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                  decoration: BoxDecoration(
                    color: GeebyColors.amberTint(isDark),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    en ? 'Possible Duplicate' : 'محتمل مكررة',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: GeebyColors.amber(isDark),
                    ),
                  ),
                )
              else
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: GeebyColors.sageTint(isDark),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '${(draft.confidence * 100).round()}%',
                    style: GeebyTypography.mono(
                      size: 10.5,
                      color: GeebyColors.sage(isDark),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),

          GeebySlidingSegment<TransactionDirection>(
            values: {
              TransactionDirection.expense: en ? 'Expense' : 'صرف',
              TransactionDirection.selfTransfer: en ? 'Transfer' : 'تحويل',
              TransactionDirection.income: en ? 'Income' : 'دخل',
            },
            selected: draft.direction,
            onChanged: (d) => onUpdate(direction: d),
          ),
          const SizedBox(height: 12),

          Row(
            children: [
              Expanded(
                flex: 4,
                child: ImageFiltered(
                  imageFilter: ImageFilter.blur(
                    sigmaX: privacyBlurred ? 6 : 0,
                    sigmaY: privacyBlurred ? 6 : 0,
                  ),
                  child: TextField(
                    controller: amountCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    style: GeebyTypography.mono(
                      size: 15,
                      weight: FontWeight.w700,
                      color: GeebyColors.ink(isDark),
                    ),
                    decoration: InputDecoration(
                      labelText: en ? 'Amount' : 'المبلغ',
                    ),
                    onChanged: (v) {
                      final n = double.tryParse(
                            ArabicNormalizer.normalize(v)
                                .replaceAll(',', '')
                                .trim(),
                          ) ??
                          0;
                      onUpdate(amount: n);
                    },
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 6,
                child: TextField(
                  controller: merchantCtrl,
                  decoration: InputDecoration(
                    labelText: en ? 'Merchant / Note' : 'الجهة / الوصف',
                  ),
                  onChanged: (v) => onUpdate(merchant: v),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: Row(
              children: sources.map((src) {
                return Padding(
                  padding: const EdgeInsetsDirectional.only(end: 6),
                  child: GeebyPillChip(
                    label: s.localizeSource(src),
                    selected: draft.sourceName == src,
                    onTap: () => onUpdate(sourceName: src),
                  ),
                );
              }).toList(),
            ),
          ),
          if (draft.direction == TransactionDirection.expense) ...[
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              child: Row(
                children: CategoriesCatalog.expenseCategories.take(6).map((c) {
                  return Padding(
                    padding: const EdgeInsetsDirectional.only(end: 6),
                    child: GeebyPillChip(
                      label: c.label(en),
                      icon: c.icon,
                      iconColor: c.color,
                      selected: draft.categoryId == c.id,
                      onTap: () => onUpdate(categoryId: c.id),
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
          const SizedBox(height: 14),
          GeebyPrimaryButton(
            label: draft.amount > 0
                ? (en
                    ? 'Save ${formatMoney(draft.amount, currency: draft.currency, isEnglish: true)}'
                    : 'حفظ ${formatMoney(draft.amount, currency: draft.currency)}')
                : (en ? 'Enter Amount to Save' : 'أدخل المبلغ للحفظ'),
            icon: CupertinoIcons.checkmark_alt,
            onPressed: () {
              if (draft.amount > 0) {
                onConfirm();
              }
            },
          ),
        ],
      ),
    );
  }
}
