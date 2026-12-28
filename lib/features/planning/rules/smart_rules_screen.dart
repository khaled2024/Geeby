import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:geeby/core/constants/categories_catalog.dart';
import 'package:geeby/core/l10n/geeby_strings.dart';
import 'package:geeby/core/theme/geeby_theme.dart';
import 'package:geeby/core/widgets/geeby_animated_scenes.dart';
import 'package:geeby/core/widgets/ios_selection_widgets.dart';
import 'package:geeby/core/widgets/liquid_glass_widgets.dart';
import 'package:geeby/app/cubit/geeby_cubit.dart';
import 'package:geeby/app/cubit/geeby_state.dart';

class SmartRulesScreen extends StatelessWidget {
  const SmartRulesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? GeebyColors.mintGlow : GeebyColors.emeraldPrimary;
    final s = GeebyStrings.of(context);
    final en = s.isEnglish;

    return LiquidGlassBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: BlocBuilder<GeebyCubit, GeebyState>(
            builder: (context, state) {
              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
                    child: Row(
                      children: [
                        LiquidGlassCircleButton(
                          icon: s.backChevron,
                          onTap: () => Navigator.pop(context),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            s.smartRules,
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(
                                  fontSize: 19,
                                  fontWeight: FontWeight.w800,
                                ),
                          ),
                        ),
                        LiquidGlassCircleButton(
                          icon: CupertinoIcons.plus,
                          iconColor: accent,
                          onTap: () => _openAddRuleSheet(context),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: state.merchantRules.isEmpty
                        ? Padding(
                            padding: const EdgeInsets.all(24),
                            child: Center(
                              child: LiquidGlassCard(
                                borderRadius: 26,
                                padding: const EdgeInsets.all(28),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const GeebyAnimatedScene(
                                      kind: GeebySceneKind.smartRules,
                                      size: 114,
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      en
                                          ? 'No custom rules yet'
                                          : 'لا توجد قواعد مخصصة بعد',
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium,
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      en
                                          ? 'Any merchant or InstaPay handle you categorize once will appear here, or tap (+) to add a rule.'
                                          : 'أي تاجر أو عنوان InstaPay تصنّفه مرة واحدة هيظهر هنا، أو اضغط (+) لإضافة قاعدة بنفسك.',
                                      textAlign: TextAlign.center,
                                      style:
                                          Theme.of(context).textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(20, 6, 20, 40),
                            physics: const BouncingScrollPhysics(),
                            itemCount: state.merchantRules.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 10),
                            itemBuilder: (context, i) {
                              final rule = state.merchantRules[i];
                              final cat = CategoriesCatalog.byId(
                                rule.isSelfTransfer
                                    ? 'self_transfer'
                                    : rule.categoryId,
                              );
                              return LiquidGlassCard(
                                borderRadius: 20,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 14,
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 40,
                                      height: 40,
                                      decoration: BoxDecoration(
                                        color:
                                            cat.color.withValues(alpha: 0.16),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Icon(
                                        cat.icon,
                                        color: cat.color,
                                        size: 19,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            rule.keyword,
                                            style: const TextStyle(
                                              fontSize: 14.5,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            rule.isSelfTransfer
                                                ? 'يُصنّف تلقائياً كـ تحويل داخلي'
                                                : 'يُصنّف تلقائياً في: ${cat.nameAr}',
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodySmall,
                                          ),
                                        ],
                                      ),
                                    ),
                                    CupertinoButton(
                                      padding: EdgeInsets.zero,
                                      minimumSize: const Size(32, 32),
                                      onPressed: () {
                                        HapticFeedback.lightImpact();
                                        context
                                            .read<GeebyCubit>()
                                            .deleteMerchantRule(rule.id);
                                      },
                                      child: const Icon(
                                        CupertinoIcons.trash,
                                        size: 18,
                                        color: GeebyColors.expenseDark,
                                      ),
                                    ),
                                  ],
                                ),
                              )
                                  .animate()
                                  .fadeIn(delay: (45 * i).ms)
                                  .slideY(begin: 0.04);
                            },
                          ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  void _openAddRuleSheet(BuildContext context) {
    final keywordCtrl = TextEditingController();
    bool isSelf = false;
    String categoryId = 'food';

    showGeebyGlassSheet<void>(
      context: context,
      builder: (sheetCtx) => StatefulBuilder(
        builder: (ctx, setModalState) => LiquidGlassSheetContainer(
          title: 'إضافة قاعدة تصنيف ذكية',
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: keywordCtrl,
                decoration: const InputDecoration(
                  labelText: 'الكلمة أو اسم التاجر / عنوان InstaPay',
                  hintText: 'مثلاً: costa أو ahmed@instapay',
                ),
              ),
              const SizedBox(height: 14),
              GeebySlidingSegment<bool>(
                values: const {
                  false: 'تصنيف فئة صرف',
                  true: 'تحويل داخلي',
                },
                selected: isSelf,
                onChanged: (v) => setModalState(() => isSelf = v),
              ),
              if (!isSelf) ...[
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: CategoriesCatalog.expenseCategories.map((cat) {
                    return GeebyPillChip(
                      label: cat.nameAr,
                      icon: cat.icon,
                      iconColor: cat.color,
                      selected: categoryId == cat.id,
                      onTap: () => setModalState(() => categoryId = cat.id),
                    );
                  }).toList(),
                ),
              ],
              const SizedBox(height: 18),
              GeebyPrimaryButton(
                label: 'حفظ القاعدة',
                onPressed: () {
                  final kw = keywordCtrl.text.trim();
                  if (kw.isEmpty) return;
                  context.read<GeebyCubit>().addCustomMerchantRule(
                        keyword: kw,
                        categoryId: categoryId,
                        isSelfTransfer: isSelf,
                      );
                  Navigator.pop(sheetCtx);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
