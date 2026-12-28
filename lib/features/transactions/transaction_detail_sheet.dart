import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:geeby/core/constants/categories_catalog.dart';
import 'package:geeby/core/data/database/geeby_database.dart';
import 'package:geeby/core/l10n/geeby_strings.dart';
import 'package:geeby/core/services/parser/arabic_normalizer.dart';
import 'package:geeby/core/services/parser/parsed_transaction.dart';
import 'package:geeby/core/theme/geeby_theme.dart';
import 'package:geeby/core/widgets/ios_selection_widgets.dart';
import 'package:geeby/core/widgets/liquid_glass_widgets.dart';
import 'package:geeby/app/cubit/geeby_cubit.dart';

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
    final amt = widget.tx.amount;
    final formattedAmt = amt <= 0
        ? ''
        : (amt == amt.roundToDouble()
            ? amt.toInt().toString()
            : amt.toStringAsFixed(2));
    _amountCtrl = TextEditingController(text: formattedAmt);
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

  String _shortCategoryLabel(String catId, bool en) {
    if (en) {
      return switch (catId) {
        'food' => 'Food',
        'groceries' => 'Groceries',
        'transport' => 'Transport',
        'bills' => 'Bills',
        'shopping' => 'Shopping',
        'subscriptions' => 'Subscrip.',
        'health' => 'Health',
        'installments' => 'Installm.',
        _ => 'Other',
      };
    }
    return switch (catId) {
      'food' => 'أكل وكافيه',
      'groceries' => 'سوبرماركت',
      'transport' => 'مواصلات',
      'bills' => 'فواتير وشحن',
      'shopping' => 'تسوق ولبس',
      'subscriptions' => 'اشتراكات',
      'health' => 'صحة ودواء',
      'installments' => 'أقساط',
      _ => 'أخرى',
    };
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final en = GeebyStrings.of(context).isEnglish;
    final selectedCat = CategoriesCatalog.byId(_categoryId);
    final accentColor = switch (_direction) {
      TransactionDirection.expense => selectedCat.color,
      TransactionDirection.income => GeebyColors.sage(isDark),
      TransactionDirection.selfTransfer => GeebyColors.cobalt(isDark),
    };
    final heroIcon = switch (_direction) {
      TransactionDirection.expense => selectedCat.icon,
      TransactionDirection.income => CupertinoIcons.arrow_down_left,
      TransactionDirection.selfTransfer =>
        CupertinoIcons.arrow_right_arrow_left,
    };
    final showRawOption = widget.tx.rawText.trim().isNotEmpty &&
        widget.tx.rawText.trim() != _noteCtrl.text.trim();

    return LiquidGlassSheetContainer(
      title: widget.tx.status == 'needs_review'
          ? (en ? 'Review Transaction' : 'مراجعة المعاملة')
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
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. Editorial Hero Card with Category Medallion, Source Pill & Amount
          AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
            decoration: BoxDecoration(
              color: GeebyColors.bg(isDark),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: accentColor.withValues(alpha: isDark ? 0.30 : 0.22),
              ),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: accentColor.withValues(
                          alpha: isDark ? 0.18 : 0.12,
                        ),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(heroIcon, size: 13.5, color: accentColor),
                          const SizedBox(width: 5),
                          Text(
                            _direction == TransactionDirection.expense
                                ? selectedCat.label(en)
                                : (_direction == TransactionDirection.income
                                    ? (en ? 'Income' : 'دخل')
                                    : (en ? 'Self Transfer' : 'تحويل داخلي')),
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: accentColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: GeebyColors.card(isDark),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: GeebyColors.border(isDark)),
                      ),
                      child: Text(
                        '${widget.tx.sourceName} • ${_formatDate(widget.tx.timestamp, en)}',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: GeebyColors.muted(isDark),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    IntrinsicWidth(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minWidth: 52),
                        child: TextField(
                          controller: _amountCtrl,
                          textAlign: TextAlign.center,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          style: GeebyTypography.serif(
                            size: 38,
                            weight: FontWeight.w700,
                            color: GeebyColors.ink(isDark),
                          ),
                          decoration: InputDecoration(
                            isDense: true,
                            filled: false,
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            contentPadding: EdgeInsets.zero,
                            hintText: '0',
                            hintStyle: GeebyTypography.serif(
                              size: 38,
                              weight: FontWeight.w700,
                              color: GeebyColors.muted(isDark)
                                  .withValues(alpha: 0.45),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      en ? 'EGP' : 'ج.م',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: GeebyColors.terra(isDark),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // 2. Direction Segment
          GeebySlidingSegment<TransactionDirection>(
            values: {
              TransactionDirection.expense: en ? 'Expense' : 'صرف',
              TransactionDirection.selfTransfer:
                  en ? 'Transfer' : 'تحويل داخلي',
              TransactionDirection.income: en ? 'Income' : 'دخل',
            },
            selected: _direction,
            onChanged: (v) => setState(() => _direction = v),
          ),

          // 3. Symmetrical 3x3 Compact Category Pills (all 9 visible, zero orphan)
          if (_direction == TransactionDirection.expense) ...[
            const SizedBox(height: 12),
            GridView.count(
              crossAxisCount: 3,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 7,
              crossAxisSpacing: 7,
              childAspectRatio: 2.65,
              children: CategoriesCatalog.expenseCategories.map((cat) {
                final selected = _categoryId == cat.id;
                return GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _categoryId = cat.id);
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 170),
                    curve: Curves.easeOutCubic,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    decoration: BoxDecoration(
                      color: selected
                          ? cat.color.withValues(alpha: isDark ? 0.22 : 0.13)
                          : GeebyColors.bg(isDark),
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(
                        color: selected
                            ? cat.color.withValues(alpha: 0.75)
                            : GeebyColors.border(isDark),
                        width: selected ? 1.4 : 1.0,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: selected
                                ? cat.color
                                : cat.color.withValues(
                                    alpha: isDark ? 0.18 : 0.12,
                                  ),
                          ),
                          child: Icon(
                            cat.icon,
                            size: 12.5,
                            color: selected ? Colors.white : cat.color,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            _shortCategoryLabel(cat.id, en),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: selected
                                  ? FontWeight.w700
                                  : FontWeight.w600,
                              color: GeebyColors.ink(isDark),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ],

          const SizedBox(height: 12),

          // 4. Crafted Tactile Details Card (Icon Badges + Inline Tags + Rule Switch)
          Container(
            decoration: BoxDecoration(
              color: GeebyColors.bg(isDark),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: GeebyColors.border(isDark)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Merchant Row
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: GeebyColors.terraTint(isDark),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          CupertinoIcons.bag_fill,
                          size: 16,
                          color: GeebyColors.terra(isDark),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: _merchantCtrl,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: GeebyColors.ink(isDark),
                          ),
                          decoration: InputDecoration(
                            isDense: true,
                            filled: false,
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            contentPadding:
                                const EdgeInsets.symmetric(vertical: 8),
                            hintText: en
                                ? 'Merchant or person name'
                                : 'اسم المكان أو المستلم',
                            hintStyle: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w400,
                              color: GeebyColors.muted(isDark),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                Divider(
                  height: 1,
                  thickness: 1,
                  color: GeebyColors.border(isDark),
                ),

                // Note & Quick Tags Row
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: GeebyColors.amberTint(isDark),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(
                              CupertinoIcons.tag_fill,
                              size: 15,
                              color: GeebyColors.amber(isDark),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(
                              controller: _noteCtrl,
                              onChanged: (_) => setState(() {}),
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w500,
                                color: GeebyColors.ink(isDark),
                              ),
                              decoration: InputDecoration(
                                isDense: true,
                                filled: false,
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                                contentPadding:
                                    const EdgeInsets.symmetric(vertical: 8),
                                hintText: en
                                    ? 'Note or trip #tag'
                                    : 'ملاحظة أو وسم رحلة (#خروجة)',
                                hintStyle: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w400,
                                  color: GeebyColors.muted(isDark),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      SizedBox(
                        height: 28,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: _presetTags.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 6),
                          itemBuilder: (_, i) {
                            final tag = _presetTags[i];
                            final on = _noteCtrl.text.contains(tag);
                            return GestureDetector(
                              onTap: () {
                                HapticFeedback.selectionClick();
                                setState(() {
                                  final t = _noteCtrl.text.trim();
                                  _noteCtrl.text = on
                                      ? t.replaceAll(tag, '').trim()
                                      : (t.isEmpty ? tag : '$t $tag');
                                });
                              },
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 150),
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 11),
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: on
                                      ? GeebyColors.terraTint(isDark)
                                      : GeebyColors.card(isDark),
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: on
                                        ? GeebyColors.terra(isDark)
                                        : GeebyColors.border(isDark),
                                  ),
                                ),
                                child: Text(
                                  tag,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: on
                                        ? GeebyColors.terra(isDark)
                                        : GeebyColors.ink(isDark),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),

                // Smart Rule Toggle Row
                if (_direction == TransactionDirection.expense) ...[
                  Divider(
                    height: 1,
                    thickness: 1,
                    color: GeebyColors.border(isDark),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 7, 8, 7),
                    child: Row(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: GeebyColors.sageTint(isDark),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            CupertinoIcons.wand_stars,
                            size: 16,
                            color: GeebyColors.sage(isDark),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            en
                                ? 'Auto-remember category for place'
                                : 'تثبيت الفئة تلقائياً لنفس المكان',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: GeebyColors.ink(isDark),
                            ),
                          ),
                        ),
                        Transform.scale(
                          scale: 0.86,
                          child: CupertinoSwitch(
                            value: _learnRule,
                            activeTrackColor: GeebyColors.terra(isDark),
                            onChanged: (v) {
                              HapticFeedback.selectionClick();
                              setState(() => _learnRule = v);
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),

          if (showRawOption) ...[
            const SizedBox(height: 6),
            Theme(
              data:
                  Theme.of(context).copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                dense: true,
                visualDensity: VisualDensity.compact,
                tilePadding: const EdgeInsets.symmetric(horizontal: 4),
                childrenPadding: const EdgeInsets.fromLTRB(4, 0, 4, 6),
                title: Text(
                  en ? 'Original SMS / notification' : 'نص الرسالة الأصلية',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: GeebyColors.muted(isDark),
                  ),
                ),
                children: [
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      widget.tx.rawText,
                      style: TextStyle(
                        fontSize: 12,
                        color: GeebyColors.muted(isDark),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 14),
          GeebyPrimaryButton(
            label: en ? 'Save Changes' : 'حفظ التعديلات',
            onPressed: _save,
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime d, bool en) {
    const ar = [
      'يناير',
      'فبراير',
      'مارس',
      'أبريل',
      'مايو',
      'يونيو',
      'يوليو',
      'أغسطس',
      'سبتمبر',
      'أكتوبر',
      'نوفمبر',
      'ديسمبر',
    ];
    const enM = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final m = (en ? enM : ar)[d.month - 1];
    final h = d.hour.toString().padLeft(2, '0');
    final min = d.minute.toString().padLeft(2, '0');
    return '${d.day} $m $h:$min';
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
