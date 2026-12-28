import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';

import 'package:geeby/core/constants/categories_catalog.dart';
import 'package:geeby/core/l10n/geeby_strings.dart';
import 'package:geeby/core/services/parser/arabic_normalizer.dart';
import 'package:geeby/core/services/parser/parsed_transaction.dart';
import 'package:geeby/core/theme/geeby_theme.dart';
import 'package:geeby/core/widgets/ios_selection_widgets.dart';
import 'package:geeby/core/widgets/liquid_glass_widgets.dart';
import 'package:geeby/features/voice/voice_quick_add_sheet.dart';
import 'package:geeby/app/cubit/geeby_cubit.dart';

class QuickAddSheet extends StatefulWidget {
  const QuickAddSheet({super.key, this.initialTab = 0});

  final int initialTab;

  @override
  State<QuickAddSheet> createState() => _QuickAddSheetState();
}

class _QuickAddSheetState extends State<QuickAddSheet> {
  late int _selectedMode;
  final _smsCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  final _merchantCtrl = TextEditingController();
  TransactionDirection _manualDir = TransactionDirection.expense;
  String _manualCategory = 'food';
  String _manualSource = 'كاش';
  String? _selectedTag;
  String? _errorText;
  bool _scanningReceipt = false;

  static const _quickAmounts = [50, 100, 200, 500, 1000];
  static const _sources = ['كاش', 'InstaPay', 'كارت بنك', 'محفظة'];
  static const _presetTags = ['#سفرية', '#العيد', '#تجهيز_الشقة', '#خروجة'];

  static const _egyptianSamples = [
    (
      labelAr: 'تحويل InstaPay',
      labelEn: 'InstaPay Transfer',
      text: 'تم تحويل مبلغ ٤٢٠ ج.م إلى breadfast@instapay بنجاح',
    ),
    (
      labelAr: 'مشتريات CIB',
      labelEn: 'CIB Purchase',
      text: 'Your card ending 4821 was debited with EGP 890.00 at CARREFOUR.',
    ),
    (
      labelAr: 'تحويل لنفسي',
      labelEn: 'Self Transfer',
      text: 'تم تحويل مبلغ 2,000 ج.م إلى khaled@instapay بنجاح',
    ),
    (
      labelAr: 'إشعار مبهم',
      labelEn: 'Vague Alert',
      text: 'تم تنفيذ معاملة جديدة على حسابك في QNB',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _selectedMode = widget.initialTab;
  }

  @override
  void dispose() {
    _smsCtrl.dispose();
    _amountCtrl.dispose();
    _merchantCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final en = GeebyStrings.of(context).isEnglish;

    return LiquidGlassSheetContainer(
      title: en ? 'Add Transaction' : 'إضافة معاملة',
      trailingAction: LiquidGlassCircleButton(
        icon: CupertinoIcons.mic_fill,
        size: 32,
        iconSize: 15,
        iconColor: GeebyColors.terra(isDark),
        onTap: () {
          final cubit = context.read<GeebyCubit>();
          Navigator.pop(context);
          showGeebyGlassSheet<void>(
            context: context,
            builder: (_) => BlocProvider.value(
              value: cubit,
              child: const VoiceQuickAddSheet(),
            ),
          );
        },
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Silky Apple Sliding Segmented Control
          GeebySlidingSegment<int>(
            values: {
              0: en ? 'Paste Bank SMS' : 'لصق رسالة بنك',
              1: en ? 'Manual Entry' : 'إدخال يدوي',
            },
            selected: _selectedMode,
            onChanged: (v) => setState(() {
              _selectedMode = v;
              _errorText = null;
            }),
          ),
          if (_errorText != null) ...[
            const SizedBox(height: 10),
            Text(
              _errorText!,
              style: TextStyle(
                fontSize: 12.5,
                color: Theme.of(context).colorScheme.error,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: 18),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 280),
            switchInCurve: Curves.easeOutCubic,
            transitionBuilder: (child, anim) => FadeTransition(
              opacity: anim,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0, 0.04),
                  end: Offset.zero,
                ).animate(anim),
                child: child,
              ),
            ),
            child: _selectedMode == 0
                ? _buildSmartPasteTab(isDark)
                : _buildManualTab(isDark),
          ),
        ],
      ),
    );
  }

  Widget _buildSmartPasteTab(bool isDark) {
    final terra = GeebyColors.terra(isDark);
    final terraTint = GeebyColors.terraTint(isDark);
    final en = GeebyStrings.of(context).isEnglish;

    return Column(
      key: const ValueKey('paste'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // On-device Apple Vision OCR Receipt Scanner button (Cairo Paper Terracotta tint)
        GestureDetector(
          onTap: _scanningReceipt ? null : _pickAndScanReceipt,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            decoration: BoxDecoration(
              color: terraTint,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: terra.withValues(alpha: 0.32),
                width: 1.0,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (_scanningReceipt)
                  const CupertinoActivityIndicator(radius: 9)
                else
                  Icon(
                    CupertinoIcons.viewfinder_circle_fill,
                    size: 19,
                    color: terra,
                  ),
                const SizedBox(width: 8),
                Text(
                  _scanningReceipt
                      ? (en ? 'Scanning receipt...' : 'جاري قراءة صورة الإيصال...')
                      : (en
                          ? 'Scan Receipt Image (OCR)'
                          : 'مسح صورة إيصال InstaPay أو بنك (OCR)'),
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: terra,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _smsCtrl,
          maxLines: 4,
          decoration: InputDecoration(
            hintText: en
                ? 'Paste bank or InstaPay SMS notification here...'
                : 'الصق نص إشعار أو رسالة SMS من البنك أو InstaPay هنا...',
            suffixIcon: IconButton(
              tooltip: en ? 'Paste from clipboard' : 'لصق من الحافظة',
              onPressed: () async {
                HapticFeedback.selectionClick();
                final data = await Clipboard.getData('text/plain');
                if (data?.text != null) {
                  _smsCtrl.text = data!.text!;
                }
              },
              icon: const Icon(CupertinoIcons.doc_on_clipboard),
            ),
          ),
        ),
        const SizedBox(height: 14),
        Text(
          en ? 'Or try a ready Egyptian sample:' : 'أو جرّب عينة مصرية جاهزة:',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context)
                    .colorScheme
                    .onSurface
                    .withValues(alpha: 0.6),
              ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _egyptianSamples.map((s) {
            final active = _smsCtrl.text == s.text;
            return GeebyPillChip(
              label: en ? s.labelEn : s.labelAr,
              selected: active,
              onTap: () => setState(() => _smsCtrl.text = s.text),
            );
          }).toList(),
        ),
        const SizedBox(height: 22),
        GeebyPrimaryButton(
          label: en ? 'Parse & Log Automatically' : 'تحليل وتسجيل تلقائي',
          icon: CupertinoIcons.checkmark_circle_fill,
          onPressed: () async {
            final text = _smsCtrl.text.trim();
            if (text.isEmpty) {
              setState(
                () => _errorText = en
                    ? 'Paste a message or pick a sample first'
                    : 'الصق نص الرسالة أو اختر عينة جاهزة أولاً',
              );
              return;
            }
            setState(() => _errorText = null);
            await context.read<GeebyCubit>().ingestRawMessage(rawText: text);
            if (mounted) Navigator.pop(context);
          },
        ),
      ],
    );
  }

  Widget _buildManualTab(bool isDark) {
    final en = GeebyStrings.of(context).isEnglish;
    return Column(
      key: const ValueKey('manual'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GeebySlidingSegment<TransactionDirection>(
          values: {
            TransactionDirection.expense: en ? 'Expense' : 'صرف فعلي',
            TransactionDirection.selfTransfer: en ? 'Self Transfer' : 'تحويل داخلي',
            TransactionDirection.income: en ? 'Income' : 'دخل',
          },
          selected: _manualDir,
          onChanged: (v) => setState(() => _manualDir = v),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _amountCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: en ? 'Amount (EGP)' : 'المبلغ (ج.م)',
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: _merchantCtrl,
                decoration: InputDecoration(
                  labelText: en ? 'Merchant / Note' : 'الجهة / الوصف',
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        // Quick 1-tap preset amounts
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          child: Row(
            children: _quickAmounts.map((amt) {
              return Padding(
                padding: const EdgeInsetsDirectional.only(end: 6),
                child: GeebyPillChip(
                  label: en ? 'EGP $amt' : '$amt ج.م',
                  selected: _amountCtrl.text.trim() == '$amt',
                  onTap: () => setState(() => _amountCtrl.text = '$amt'),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 10),
        // Payment source selector
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          child: Row(
            children: _sources.map((src) {
              return Padding(
                padding: const EdgeInsetsDirectional.only(end: 6),
                child: GeebyPillChip(
                  label: GeebyStrings.of(context).localizeSource(src),
                  selected: _manualSource == src,
                  onTap: () => setState(() => _manualSource = src),
                ),
              );
            }).toList(),
          ),
        ),
        if (_manualDir == TransactionDirection.expense) ...[
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: CategoriesCatalog.expenseCategories.take(6).map((cat) {
              return GeebyPillChip(
                label: cat.label(en),
                icon: cat.icon,
                iconColor: cat.color,
                selected: _manualCategory == cat.id,
                onTap: () => setState(() => _manualCategory = cat.id),
              );
            }).toList(),
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: Row(
              children: (en
                      ? const ['#Trip', '#Eid', '#Home', '#Outing']
                      : _presetTags)
                  .map((tag) {
                final active = _selectedTag == tag;
                return Padding(
                  padding: const EdgeInsetsDirectional.only(end: 6),
                  child: GeebyPillChip(
                    label: tag,
                    selected: active,
                    onTap: () =>
                        setState(() => _selectedTag = active ? null : tag),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
        const SizedBox(height: 20),
        GeebyPrimaryButton(
          label: en ? 'Add Transaction' : 'إضافة المعاملة',
          onPressed: () async {
            final normalizedAmount = ArabicNormalizer.normalize(_amountCtrl.text)
                .replaceAll(',', '')
                .trim();
            final amount = double.tryParse(normalizedAmount) ?? 0;
            if (amount <= 0) {
              setState(
                () => _errorText = en
                    ? 'Enter a valid amount greater than 0'
                    : 'اكتب مبلغاً صحيحاً أكبر من 0',
              );
              return;
            }
            setState(() => _errorText = null);
            await context.read<GeebyCubit>().addManualTransaction(
                  amount: amount,
                  direction: _manualDir,
                  categoryId: _manualDir == TransactionDirection.income
                      ? 'income'
                      : _manualDir == TransactionDirection.selfTransfer
                          ? 'self_transfer'
                          : _manualCategory,
                  sourceName: _manualSource,
                  merchant: _merchantCtrl.text.trim().isEmpty
                      ? null
                      : _merchantCtrl.text.trim(),
                  note: _selectedTag,
                );
            if (mounted) Navigator.pop(context);
          },
        ),
      ],
    );
  }

  Future<void> _pickAndScanReceipt() async {
    HapticFeedback.lightImpact();
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(source: ImageSource.gallery);
      if (picked == null || !mounted) return;

      setState(() {
        _scanningReceipt = true;
        _errorText = null;
      });

      final extracted =
          await context.read<GeebyCubit>().scanReceiptImage(picked.path);
      if (!mounted) return;

      setState(() => _scanningReceipt = false);

      if (extracted == null || extracted.trim().isEmpty) {
        setState(() {
          _errorText =
              'تعذر قراءة النص من الصورة — تأكد إنها صورة واضحة لإيصال InstaPay';
        });
        return;
      }

      setState(() {
        _smsCtrl.text = extracted.trim();
        _errorText = null;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _scanningReceipt = false;
          _errorText = 'تعذر فتح مكتبة الصور';
        });
      }
    }
  }
}
