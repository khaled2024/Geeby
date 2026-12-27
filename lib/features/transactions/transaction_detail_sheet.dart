import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/database/categories_catalog.dart';
import '../../core/database/geeby_database.dart';
import '../../core/l10n/geeby_strings.dart';
import '../../core/parser/arabic_normalizer.dart';
import '../../core/parser/parsed_transaction.dart';
import '../../core/theme/geeby_theme.dart';
import '../../core/widgets/ios_selection_widgets.dart';
import '../../core/widgets/liquid_glass_widgets.dart';
import 'cubit/geeby_cubit.dart';

class TransactionDetailSheet extends StatefulWidget {
  const TransactionDetailSheet({super.key, required this.tx});

  final Transaction tx;

  @override
  State<TransactionDetailSheet> createState() => _TransactionDetailSheetState();
}

class _TransactionDetailSheetState extends State<TransactionDetailSheet> {
  late final TextEditingController _amountCtrl;
  late final TextEditingController _merchantCtrl;
  late final TextEditingController _noteCtrl;
  late TransactionDirection _direction;
  late String _categoryId;
  bool _learnRule = true;

  static const _presetTags = ['#سفرية', '#العيد', '#تجهيز_الشقة', '#خروجة'];

  @override
  void initState() {
    super.initState();
    _amountCtrl = TextEditingController(
      text: widget.tx.amount > 0 ? widget.tx.amount.toStringAsFixed(2) : '',
    );
    _merchantCtrl = TextEditingController(
      text: widget.tx.merchantOrRecipient ?? '',
    );
    _noteCtrl = TextEditingController(text: widget.tx.note ?? '');
    _direction = TransactionDirection.values[widget.tx.direction.clamp(0, 2)];
    _categoryId = widget.tx.categoryId;
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _merchantCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final en = GeebyStrings.of(context).isEnglish;

    return LiquidGlassSheetContainer(
      title: widget.tx.status == 'needs_review'
          ? (en ? 'Review & Confirm' : 'مراجعة وتأكيد المعاملة')
          : (en ? 'Transaction Details' : 'تفاصيل المعاملة'),
      trailingAction: LiquidGlassCircleButton(
        icon: CupertinoIcons.trash,
        size: 32,
        iconSize: 15,
        iconColor: isDark ? GeebyColors.expenseDark : GeebyColors.expenseLight,
        onTap: () {
          HapticFeedback.mediumImpact();
          context.read<GeebyCubit>().deleteTransaction(widget.tx.id);
          Navigator.pop(context);
        },
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.tx.rawText.isNotEmpty) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.06)
                    : Colors.black.withValues(alpha: 0.045),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    en
                        ? 'Original Notification (${widget.tx.sourceName})'
                        : 'نص الإشعار الأصلي (${widget.tx.sourceName})',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    widget.tx.rawText,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],
            GeebySlidingSegment<TransactionDirection>(
              values: {
                TransactionDirection.expense: en ? 'Expense' : 'صرف فعلي',
                TransactionDirection.selfTransfer:
                    en ? 'Self Transfer' : 'تحويل داخلي',
                TransactionDirection.income: en ? 'Income' : 'دخل',
              },
              selected: _direction,
              onChanged: (v) => setState(() => _direction = v),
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
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _merchantCtrl,
                    decoration: InputDecoration(
                      labelText: en ? 'Merchant / Recipient' : 'التاجر / المستلم',
                    ),
                  ),
                ),
              ],
            ),
            if (_direction == TransactionDirection.expense) ...[
              const SizedBox(height: 16),
              Text(
                en ? 'Category' : 'الفئة',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withValues(alpha: 0.6),
                    ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: CategoriesCatalog.expenseCategories.map((cat) {
                  return GeebyPillChip(
                    label: cat.label(en),
                    icon: cat.icon,
                    iconColor: cat.color,
                    selected: _categoryId == cat.id,
                    onTap: () => setState(() => _categoryId = cat.id),
                  );
                }).toList(),
              ),
            ],
            const SizedBox(height: 14),
            TextField(
              controller: _noteCtrl,
              decoration: InputDecoration(
                labelText: en
                    ? 'Trip / Event Tag (e.g. #dahab_trip)'
                    : 'وسم رحلة / مناسبة (مثلاً #سفرية_دهب)',
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: _presetTags.map((tag) {
                return GeebyPillChip(
                  label: tag,
                  selected: _noteCtrl.text.contains(tag),
                  onTap: () => setState(() => _noteCtrl.text = tag),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    en
                        ? 'Auto-learn rule for this merchant'
                        : 'تعلّم القاعدة تلقائياً لهذه الجهة مستقبلاً',
                    style: const TextStyle(fontSize: 13.5),
                  ),
                ),
                CupertinoSwitch(
                  value: _learnRule,
                  activeTrackColor: isDark
                      ? GeebyColors.mintGlow
                      : GeebyColors.emeraldPrimary,
                  onChanged: (v) {
                    HapticFeedback.selectionClick();
                    setState(() => _learnRule = v);
                  },
                ),
              ],
            ),
            const SizedBox(height: 18),
            GeebyPrimaryButton(
              label: en ? 'Save & Confirm' : 'حفظ وتأكيد',
              onPressed: _save,
            ),
          ],
        ),
    );
  }

  Future<void> _save() async {
    final normalized = ArabicNormalizer.normalize(_amountCtrl.text)
        .replaceAll(',', '')
        .trim();
    final amount = double.tryParse(normalized) ?? 0;
    if (amount <= 0) return;

    await context.read<GeebyCubit>().confirmReviewTransaction(
          tx: widget.tx,
          amount: amount,
          direction: _direction,
          categoryId: _categoryId,
          merchant: _merchantCtrl.text.trim(),
          note: _noteCtrl.text.trim(),
          learnRule: _learnRule,
        );
    if (mounted) Navigator.pop(context);
  }
}
