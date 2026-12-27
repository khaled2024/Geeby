import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/l10n/geeby_strings.dart';
import '../../core/parser/parsed_transaction.dart';
import '../../core/theme/geeby_theme.dart';
import '../../core/widgets/calm_animated_widgets.dart';
import '../../core/widgets/geeby_animated_scenes.dart';
import '../../core/widgets/liquid_glass_widgets.dart';
import '../transactions/cubit/geeby_cubit.dart';
import '../transactions/cubit/geeby_state.dart';
import '../transactions/transaction_detail_sheet.dart';

class TripsTagsScreen extends StatelessWidget {
  const TripsTagsScreen({super.key});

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
              final byTag = state.transactionsByTag;
              final tags = byTag.keys.toList();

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
                            en ? 'Trips & Events (#Tags)' : 'الرحلات والمناسبات (#Tags)',
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(
                                  fontSize: 19,
                                  fontWeight: FontWeight.w800,
                                ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: tags.isEmpty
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
                                      kind: GeebySceneKind.tripPlane,
                                      size: 114,
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      en
                                          ? 'Track trips & events spending'
                                          : 'تتبع مصاريف سفرياتك ومناسباتك',
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium,
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      en
                                          ? 'Add a tag like #trip or #eid when logging a transaction to group all event expenses here automatically.'
                                          : 'عند إضافة أو تعديل أي معاملة، اختر وسم زي #سفرية_دهب أو #العيد أو #تجهيز_الشقة لتجميع كل مصاريف الحدث هنا تلقائياً.',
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
                            itemCount: tags.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 14),
                            itemBuilder: (context, i) {
                              final tag = tags[i];
                              final items = byTag[tag]!;
                              final totalEgp = items
                                  .where((t) =>
                                      t.direction ==
                                      TransactionDirection.expense.index)
                                  .fold<double>(
                                    0.0,
                                    (s, t) =>
                                        s + state.toEgp(t.amount, t.currency),
                                  );

                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Padding(
                                    padding:
                                        const EdgeInsets.fromLTRB(4, 0, 4, 8),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Row(
                                          children: [
                                            Icon(
                                              CupertinoIcons.tag_fill,
                                              size: 15,
                                              color: accent,
                                            ),
                                            const SizedBox(width: 6),
                                            Text(
                                              tag,
                                              style: TextStyle(
                                                fontSize: 15,
                                                fontWeight: FontWeight.w800,
                                                color: accent,
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Text(
                                              '(${items.length})',
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .bodySmall,
                                            ),
                                          ],
                                        ),
                                        AnimatedAmountText(
                                          amount: totalEgp,
                                          blurred: state.privacyBlurEnabled,
                                          style: const TextStyle(
                                            fontSize: 14.5,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  TransactionGroup(
                                    children: [
                                      for (final tx in items)
                                        TransactionTileCard(
                                          tx: tx,
                                          blurred: state.privacyBlurEnabled,
                                          onTap: () => showGeebyGlassSheet<void>(
                                            context: context,
                                            builder: (_) => BlocProvider.value(
                                              value: context.read<GeebyCubit>(),
                                              child:
                                                  TransactionDetailSheet(tx: tx),
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ],
                              )
                                  .animate()
                                  .fadeIn(delay: (50 * i).ms)
                                  .slideY(begin: 0.05);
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
}
