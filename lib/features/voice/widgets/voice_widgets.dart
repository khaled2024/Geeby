part of '../voice_quick_add_sheet.dart';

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
