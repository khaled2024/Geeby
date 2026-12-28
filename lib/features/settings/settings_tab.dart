import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:geeby/core/l10n/geeby_strings.dart';
import 'package:geeby/core/services/parser/arabic_normalizer.dart';
import 'package:geeby/core/theme/geeby_theme.dart';
import 'package:geeby/core/widgets/calm_animated_widgets.dart';
import 'package:geeby/core/widgets/ios_selection_widgets.dart';
import 'package:geeby/core/widgets/liquid_glass_widgets.dart';
import 'package:geeby/features/planning/budgets/category_budgets_screen.dart';
import 'package:geeby/features/planning/commitments/commitments_screen.dart';
import 'package:geeby/features/planning/debts/debts_split_screen.dart';
import 'package:geeby/features/settings/io/import_export_sheet.dart';
import 'package:geeby/features/onboarding/onboarding_screen.dart';
import 'package:geeby/features/planning/rules/smart_rules_screen.dart';
import 'package:geeby/features/planning/savings/savings_goals_screen.dart';
import 'package:geeby/features/settings/security/security_backup_screen.dart';
import 'package:geeby/app/cubit/geeby_cubit.dart';
import 'package:geeby/app/cubit/geeby_state.dart';
import 'package:geeby/features/settings/guides/android_video_guide.dart';
import 'package:geeby/features/settings/guides/shortcuts_video_guide.dart';

part 'widgets/settings_sheets.dart';
part 'widgets/settings_rows.dart';

class SettingsTab extends StatelessWidget {
  const SettingsTab({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = GeebyColors.terra(isDark);
    final isAndroid = Platform.isAndroid;
    final s = GeebyStrings.of(context);

    return BlocBuilder<GeebyCubit, GeebyState>(
      builder: (context, state) {
        final syncHealthy = isAndroid
            ? (state.notificationAccessGranted &&
                state.batteryOptimizationIgnored)
            : true;

        return ListView(
          padding: EdgeInsets.fromLTRB(
            20,
            MediaQuery.of(context).padding.top + 14,
            20,
            118,
          ),
          physics: const BouncingScrollPhysics(),
          children: [
            // ── Cairo Paper Editorial Header + Local Ledger Pill ──
            Row(
              children: [
                Expanded(
                  child: Text(
                    s.settingsTitle,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: GeebyColors.terraTint(isDark),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: syncHealthy
                              ? GeebyColors.terra(isDark)
                              : GeebyColors.amber(isDark),
                        ),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        s.isEnglish ? 'Local Ledger' : 'سجل محلي',
                        style: TextStyle(
                          color: GeebyColors.terra(isDark),
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ).animate().fadeIn(duration: 300.ms).slideY(begin: -0.04),
            const SizedBox(height: 14),

            // ── Cairo Paper On-Device Ledger Card ──
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                color: GeebyColors.card(isDark),
                border: Border.all(
                  color: GeebyColors.border(isDark),
                  width: 1.0,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(
                        color: GeebyColors.border(isDark),
                        width: 1.0,
                      ),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Image.asset(
                        'assets/icon/geeby_icon.png',
                        width: 48,
                        height: 48,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                  const SizedBox(width: 13),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.vaultTitle,
                          style: TextStyle(
                            color: GeebyColors.ink(isDark),
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          s.isEnglish
                              ? '${state.userAccounts.length} accounts • ${state.transactions.length} entries • stays on device'
                              : '${state.userAccounts.length} حساب • ${state.transactions.length} معاملة • على جهازك فقط',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: GeebyColors.muted(isDark),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ).animate().fadeIn(delay: 40.ms, duration: 340.ms).slideY(begin: 0.04),
            const SizedBox(height: 18),

            // ── Section 1: BUDGET & CYCLE (1:1 Cairo Paper Settings) ──
            GeebyGroupedSection(
              header: s.isEnglish ? 'Budget & Cycle' : 'الميزانية ودورة الشهر',
              children: [
                _EditorialSettingsRow(
                  title: s.isEnglish ? 'Monthly Budget' : 'الميزانية الشهرية',
                  subtitle: s.isEnglish
                      ? 'Reset on salary day'
                      : 'تتجدد تلقائياً يوم المرتب',
                  trailing: Text(
                    formatMoney(state.monthlyBudget, isEnglish: s.isEnglish),
                    style: GeebyTypography.mono(
                      size: 13.5,
                      weight: FontWeight.w600,
                      color: GeebyColors.terra(isDark),
                    ),
                  ),
                  showChevron: false,
                  onTap: () => _openBudgetCycleSheet(context),
                ),
                _EditorialSettingsRow(
                  title: s.isEnglish ? 'Salary Day' : 'يوم بداية الشهر (المرتب)',
                  trailing: Text(
                    s.isEnglish
                        ? 'Day ${state.billingCycleStartDay} of month'
                        : 'يوم ${state.billingCycleStartDay} في الشهر',
                    style: GeebyTypography.mono(
                      size: 13,
                      weight: FontWeight.w600,
                      color: GeebyColors.ink(isDark),
                    ),
                  ),
                  showChevron: false,
                  onTap: () => _openBudgetCycleSheet(context),
                ),
                _EditorialSettingsRow(
                  title: s.isEnglish ? 'Language' : 'اللغة • Language',
                  trailing: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: GeebyColors.elevated(isDark),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: GeebyColors.border(isDark)),
                    ),
                    child: Text(
                      state.localeCode == 'en'
                          ? 'English (LTR)'
                          : 'العربية (RTL)',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: GeebyColors.terra(isDark),
                      ),
                    ),
                  ),
                  showChevron: false,
                  onTap: () => context.read<GeebyCubit>().setLocaleCode(
                        state.localeCode == 'en' ? 'ar' : 'en',
                      ),
                ),
              ],
            ).animate().fadeIn(delay: 70.ms, duration: 320.ms).slideY(begin: 0.04),
            const SizedBox(height: 18),

            // ── Section 2: PARSERS & SECURITY (1:1 Cairo Paper Settings) ──
            GeebyGroupedSection(
              header: s.isEnglish ? 'Parsers & Security' : 'الربط والأمان',
              children: [
                _EditorialToggleRow(
                  title: s.darkMode,
                  subtitle: s.isEnglish
                      ? 'Warm espresso paper night mode'
                      : 'الوضع الليلي الدافئ للعين',
                  value: isDark,
                  onChanged: (_) => context.read<GeebyCubit>().toggleThemeMode(),
                ),
                _EditorialToggleRow(
                  title: s.isEnglish ? 'Face ID Lock' : 'قفل بالبصمة / Face ID',
                  subtitle: s.isEnglish
                      ? 'Require biometrics on open'
                      : 'تأمين التطبيق عند الفتح',
                  value: state.biometricLockEnabled,
                  onChanged: (_) => _push(context, const SecurityBackupScreen()),
                ),
                if (isAndroid) ...[
                  _EditorialSettingsRow(
                    title: s.isEnglish
                        ? 'Bank & InstaPay Notification Access'
                        : 'إذن إشعارات البنوك وInstaPay',
                    subtitle: s.isEnglish
                        ? 'CIB, Banque Misr, NBE, QNB, InstaPay'
                        : 'CIB وبنك مصر والأهلي وQNB وInstaPay',
                    trailing: Text(
                      state.notificationAccessGranted ? s.enabled : s.enable,
                      style: GeebyTypography.mono(
                        size: 12,
                        weight: FontWeight.w600,
                        color: state.notificationAccessGranted
                            ? GeebyColors.sage(isDark)
                            : GeebyColors.amber(isDark),
                      ),
                    ),
                    onTap: () => context
                        .read<GeebyCubit>()
                        .openNotificationSettings(),
                  ),
                  _EditorialSettingsRow(
                    title: s.isEnglish
                        ? 'Battery Optimization Exclusion'
                        : 'استثناء توفير البطارية',
                    trailing: Text(
                      state.batteryOptimizationIgnored ? s.enabled : s.enable,
                      style: GeebyTypography.mono(
                        size: 12,
                        weight: FontWeight.w600,
                        color: state.batteryOptimizationIgnored
                            ? GeebyColors.sage(isDark)
                            : GeebyColors.amber(isDark),
                      ),
                    ),
                    onTap: () =>
                        context.read<GeebyCubit>().openBatterySettings(),
                  ),
                  _EditorialSettingsRow(
                    title: s.isEnglish
                        ? 'Android Auto-Capture Video Guide'
                        : 'فيديو شرح التفعيل التلقائي',
                    trailing: Text(
                      '15s',
                      style: GeebyTypography.mono(
                        size: 12,
                        color: GeebyColors.muted(isDark),
                      ),
                    ),
                    onTap: () => showGeebyGlassSheet<void>(
                      context: context,
                      builder: (_) => BlocProvider.value(
                        value: context.read<GeebyCubit>(),
                        child: const AndroidSetupVideoGuideSheet(),
                      ),
                    ),
                  ),
                ] else
                  _EditorialSettingsRow(
                    title: s.iosShortcutsGuide,
                    subtitle: s.isEnglish
                        ? 'Auto-log bank SMS silently on iPhone'
                        : 'تسجيل رسائل البنوك تلقائياً على الآيفون',
                    onTap: () => _openIosShortcutsSheet(context, accent),
                  ),
              ],
            ).animate().fadeIn(delay: 110.ms, duration: 320.ms).slideY(begin: 0.04),
            const SizedBox(height: 18),

            // ── Section 3: EGYPTIAN FINANCE TOOLS (2×2 Grid 1:1 Cairo Paper) ──
            Padding(
              padding: const EdgeInsets.fromLTRB(6, 0, 6, 10),
              child: Text(
                (s.isEnglish ? 'Egyptian Finance Tools' : 'أدواتك المالية')
                    .toUpperCase(),
                style: GeebyTypography.sectionLabel(
                  isDark,
                  isEnglish: s.isEnglish,
                ),
              ),
            ),
            Row(
              children: [
                Expanded(
                  child: _FinanceToolCard(
                    icon: CupertinoIcons.calendar_today,
                    iconColor: GeebyColors.terra(isDark),
                    label: s.isEnglish ? 'Bills & ValU' : 'الأقساط والفواتير',
                    onTap: () => _push(context, const CommitmentsScreen()),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _FinanceToolCard(
                    icon: CupertinoIcons.chart_pie,
                    iconColor: GeebyColors.sage(isDark),
                    label: s.isEnglish ? 'Category Caps' : 'ميزانيات الفئات',
                    onTap: () => _push(context, const CategoryBudgetsScreen()),
                  ),
                ),
              ],
            ).animate().fadeIn(delay: 140.ms, duration: 320.ms).slideY(begin: 0.04),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _FinanceToolCard(
                    icon: CupertinoIcons.person_2_fill,
                    iconColor: GeebyColors.cobalt(isDark),
                    label: s.isEnglish ? 'Debts & Split' : 'ليك وعليك',
                    onTap: () => _push(context, const DebtsSplitScreen()),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _FinanceToolCard(
                    icon: CupertinoIcons.star_fill,
                    iconColor: GeebyColors.amber(isDark),
                    label: s.isEnglish ? 'Savings & Goals' : 'الجمعيات والأهداف',
                    onTap: () => _push(context, const SavingsGoalsScreen()),
                  ),
                ),
              ],
            ).animate().fadeIn(delay: 165.ms, duration: 320.ms).slideY(begin: 0.04),
            const SizedBox(height: 18),

            // ── Section 4: ACCOUNTS & PREFERENCES ──
            GeebyGroupedSection(
              header: s.isEnglish ? 'Accounts & Preferences' : 'الحسابات والتخصيص',
              children: [
                _EditorialSettingsRow(
                  title: s.myAccounts,
                  trailing: Text(
                    state.userAccounts.isEmpty
                        ? s.add
                        : '${state.userAccounts.length}',
                    style: GeebyTypography.mono(
                      size: 12.5,
                      color: GeebyColors.terra(isDark),
                    ),
                  ),
                  onTap: () => _openAccountsSheet(context),
                ),
                _EditorialSettingsRow(
                  title: s.fxRates,
                  trailing: Text(
                    'USD ${state.fxRates['USD']?.toStringAsFixed(0) ?? '50'}',
                    style: GeebyTypography.mono(
                      size: 12.5,
                      color: GeebyColors.muted(isDark),
                    ),
                  ),
                  onTap: () => _openFxRatesSheet(context),
                ),
                _EditorialSettingsRow(
                  title: s.smartRules,
                  trailing: Text(
                    '${state.merchantRules.length}',
                    style: GeebyTypography.mono(
                      size: 12.5,
                      color: GeebyColors.muted(isDark),
                    ),
                  ),
                  onTap: () => _push(context, const SmartRulesScreen()),
                ),
                _EditorialSettingsRow(
                  title: s.isEnglish
                      ? 'Import & Export (Excel / CSV)'
                      : 'استيراد وتصدير Excel / CSV',
                  subtitle: s.isEnglish
                      ? '2-sheet Excel report or import with duplicate check'
                      : 'تصدير شيتين أو استيراد مع فحص التكرار',
                  onTap: () => showGeebyGlassSheet<void>(
                    context: context,
                    builder: (_) => BlocProvider.value(
                      value: context.read<GeebyCubit>(),
                      child: const ImportExportSheet(),
                    ),
                  ),
                ),
                _EditorialSettingsRow(
                  title: s.appFont,
                  trailing: Text(
                    state.fontFamily.label,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: GeebyColors.muted(isDark),
                    ),
                  ),
                  onTap: () => _openFontSheet(context, state.fontFamily),
                ),
                _EditorialSettingsRow(
                  title: s.previewOnboarding,
                  onTap: () => _push(context, const OnboardingScreen()),
                ),
              ],
            ).animate().fadeIn(delay: 200.ms, duration: 320.ms).slideY(begin: 0.04),
            const SizedBox(height: 24),

            // ── Minimalist Footer ──
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  CupertinoIcons.checkmark_shield_fill,
                  size: 14,
                  color: accent.withValues(alpha: 0.7),
                ),
                const SizedBox(width: 6),
                Text(
                  s.footerPrivacy,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: 11.5,
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withValues(alpha: 0.48),
                      ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  void _push(BuildContext context, Widget screen) {
    HapticFeedback.selectionClick();
    Navigator.of(context).push(
      CupertinoPageRoute<void>(
        builder: (_) => BlocProvider.value(
          value: context.read<GeebyCubit>(),
          child: screen,
        ),
      ),
    );
  }

  // ── Sheet 1: Live Font Picker ──
}
