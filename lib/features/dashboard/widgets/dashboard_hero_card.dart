part of '../dashboard_tab.dart';

class _HeroCard extends StatelessWidget {
  const _HeroCard({
    required this.state,
    required this.spots,
    required this.onEditBudget,
  });

  final GeebyState state;
  final List<FlSpot> spots;
  final VoidCallback onEditBudget;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final s = GeebyStrings.of(context);
    final remaining = (state.monthlyBudget - state.monthlyExpenses).clamp(
      0.0,
      9999999.0,
    );
    final pctUsed = (state.budgetProgress * 100).clamp(0.0, 999.0);
    final terra = GeebyColors.terra(isDark);
    final terraTint = GeebyColors.terraTint(isDark);

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
      decoration: BoxDecoration(
        color: GeebyColors.card(isDark),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: GeebyColors.border(isDark), width: 1.0),
        boxShadow: [
          BoxShadow(
            color: GeebyColors.emeraldDeep.withValues(
              alpha: isDark ? 0.22 : 0.04,
            ),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Row 1: Editorial uppercase label on start, Terracotta budget pill on end
          Row(
            children: [
              Expanded(
                child: Text(
                  s.monthlyExpenses.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: GeebyColors.muted(isDark),
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: s.isEnglish ? 0.7 : 0,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: onEditBudget,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: terraTint,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '${s.budget} ${formatMoney(state.monthlyBudget, isEnglish: s.isEnglish)} • ${s.day} ${state.billingCycleStartDay}',
                    style: GeebyTypography.mono(
                      size: 10.5,
                      weight: FontWeight.w600,
                      color: terra,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Row 2: Big Editorial Amount on start + Terracotta Sparkline on end
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: AnimatedAmountText(
                  amount: state.monthlyExpenses,
                  blurred: state.privacyBlurEnabled,
                  style: GeebyTypography.serif(
                    size: 35,
                    weight: FontWeight.w700,
                    color: GeebyColors.ink(isDark),
                    letterSpacing: -0.8,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                width: 104,
                height: 36,
                child: LineChart(
                  LineChartData(
                    minY: 0,
                    gridData: const FlGridData(show: false),
                    titlesData: const FlTitlesData(show: false),
                    borderData: FlBorderData(show: false),
                    lineTouchData: const LineTouchData(enabled: false),
                    lineBarsData: [
                      LineChartBarData(
                        spots: state.monthlyExpenses > 0
                            ? spots
                            : const [FlSpot(0, 1), FlSpot(1, 1), FlSpot(2, 1)],
                        isCurved: true,
                        curveSmoothness: 0.3,
                        barWidth: 2.3,
                        color: terra,
                        dotData: FlDotData(
                          show: true,
                          checkToShowDot: (spot, barData) =>
                              spot == barData.spots.last,
                          getDotPainter: (_, _, _, _) => FlDotCirclePainter(
                            radius: 3.4,
                            color: terra,
                            strokeWidth: 0,
                          ),
                        ),
                        belowBarData: BarAreaData(show: false),
                      ),
                    ],
                  ),
                  duration: const Duration(milliseconds: 700),
                  curve: Curves.easeOutCubic,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Row 3: Crisp Terracotta Progress Bar
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: state.budgetProgress),
              duration: const Duration(milliseconds: 540),
              curve: Curves.easeOutCubic,
              builder: (context, v, _) => LinearProgressIndicator(
                value: v,
                minHeight: 6,
                backgroundColor: isDark
                    ? GeebyColors.darkElevated
                    : GeebyColors.lightBg,
                valueColor: AlwaysStoppedAnimation(terra),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                s.isEnglish
                    ? '${pctUsed.toStringAsFixed(1)}% used'
                    : 'استهلكت ${pctUsed.toStringAsFixed(1)}%',
                style: TextStyle(
                  color: GeebyColors.muted(isDark),
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Text(
                '${formatMoney(remaining, isEnglish: s.isEnglish)} ${s.remaining}',
                style: TextStyle(
                  color: GeebyColors.muted(isDark),
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(height: 0.8, color: GeebyColors.border(isDark)),
          const SizedBox(height: 14),

          // Row 4: Flat 3-column Cairo Paper summary with outline icons & hairline dividers
          IntrinsicHeight(
            child: Row(
              children: [
                _HeroStat(
                  icon: CupertinoIcons.arrow_down_left,
                  label: s.income,
                  amount: state.monthlyIncome,
                  blurred: state.privacyBlurEnabled,
                  color: GeebyColors.sage(isDark),
                  prefix: state.monthlyIncome > 0 ? '+' : '',
                  isFirst: true,
                ),
                VerticalDivider(
                  width: 1,
                  thickness: 1,
                  color: GeebyColors.border(isDark),
                ),
                _HeroStat(
                  icon: CupertinoIcons.arrow_right_arrow_left,
                  label: s.isEnglish ? 'Transfers' : 'تحويلات',
                  amount: state.monthlySelfTransfers,
                  blurred: state.privacyBlurEnabled,
                  color: GeebyColors.cobalt(isDark),
                ),
                VerticalDivider(
                  width: 1,
                  thickness: 1,
                  color: GeebyColors.border(isDark),
                ),
                _HeroStat(
                  icon: CupertinoIcons.checkmark_shield,
                  label: s.isEnglish ? 'Free' : 'حر للصرف',
                  amount: state.freeToSpendRemaining,
                  blurred: state.privacyBlurEnabled,
                  color: GeebyColors.ink(isDark),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroStat extends StatelessWidget {
  const _HeroStat({
    required this.icon,
    required this.label,
    required this.amount,
    required this.blurred,
    required this.color,
    this.prefix = '',
    this.isFirst = false,
  });

  final IconData icon;
  final String label;
  final double amount;
  final bool blurred;
  final Color color;
  final String prefix;
  final bool isFirst;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final rawNum = formatMoney(amount, isEnglish: true).replaceFirst('EGP ', '');

    return Expanded(
      child: Padding(
        padding: EdgeInsetsDirectional.only(
          start: isFirst ? 0 : 12,
          end: 6,
          top: 2,
          bottom: 2,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 13.5, color: color),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: GeebyColors.muted(isDark),
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            ImageFiltered(
              imageFilter: ImageFilter.blur(
                sigmaX: blurred ? 7 : 0,
                sigmaY: blurred ? 7 : 0,
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  '$prefix$rawNum',
                  maxLines: 1,
                  style: GeebyTypography.mono(
                    size: 15.5,
                    weight: FontWeight.w700,
                    color: color,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

