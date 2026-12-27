import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/l10n/geeby_strings.dart';
import '../../core/parser/arabic_normalizer.dart';
import '../../core/theme/geeby_theme.dart';
import '../../core/widgets/calm_animated_widgets.dart';
import '../../core/widgets/ios_selection_widgets.dart';
import '../../core/widgets/liquid_glass_widgets.dart';
import '../budgets/category_budgets_screen.dart';
import '../commitments/commitments_screen.dart';
import '../debts/debts_split_screen.dart';
import '../io/import_export_sheet.dart';
import '../onboarding/onboarding_screen.dart';
import '../rules/smart_rules_screen.dart';
import '../savings/savings_goals_screen.dart';
import '../security/security_backup_screen.dart';
import '../transactions/cubit/geeby_cubit.dart';
import '../transactions/cubit/geeby_state.dart';
import 'android_video_guide.dart';
import 'shortcuts_video_guide.dart';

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
  void _openFontSheet(BuildContext context, GeebyFont current) {
    showGeebyGlassSheet<void>(
      context: context,
      builder: (sheetCtx) => BlocProvider.value(
        value: context.read<GeebyCubit>(),
        child: BlocBuilder<GeebyCubit, GeebyState>(
          buildWhen: (p, c) => p.fontFamily != c.fontFamily,
          builder: (ctx, state) {
            final en = GeebyStrings.of(ctx).isEnglish;
            return LiquidGlassSheetContainer(
              title: en ? 'App Font' : 'اختيار خط التطبيق',
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: GeebyFont.values.map((font) {
                  final selected = state.fontFamily == font;
                  final accent = Theme.of(ctx).colorScheme.primary;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: GestureDetector(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        ctx.read<GeebyCubit>().setFontFamily(font);
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          color: selected
                              ? accent.withValues(alpha: 0.14)
                              : Theme.of(ctx)
                                  .colorScheme
                                  .onSurface
                                  .withValues(alpha: 0.045),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: selected ? accent : Colors.transparent,
                            width: 1.2,
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                font.label,
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: selected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                ),
                              ),
                            ),
                            if (selected)
                              Icon(
                                CupertinoIcons.checkmark_circle_fill,
                                size: 20,
                                color: accent,
                              ),
                          ],
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            );
          },
        ),
      ),
    );
  }

  // ── Sheet 2: My Accounts Manager (Add, Edit & Delete) ──
  void _openAccountsSheet(BuildContext context) {
    final nameCtrl = TextEditingController();
    final bankCtrl = TextEditingController(text: 'InstaPay');
    final idCtrl = TextEditingController();
    int? editingId;

    showGeebyGlassSheet<void>(
      context: context,
      builder: (sheetCtx) => BlocProvider.value(
        value: context.read<GeebyCubit>(),
        child: StatefulBuilder(
          builder: (ctx, setModalState) => BlocBuilder<GeebyCubit, GeebyState>(
            builder: (ctx, state) {
              final en = GeebyStrings.of(ctx).isEnglish;
              return LiquidGlassSheetContainer(
                title: en
                    ? 'My Accounts (Self-Transfers)'
                    : 'حساباتي (لفصل التحويلات الداخلية)',
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (state.userAccounts.isNotEmpty) ...[
                      ...state.userAccounts.map(
                        (acc) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 11,
                            ),
                            decoration: BoxDecoration(
                              color: editingId == acc.id
                                  ? Theme.of(ctx)
                                      .colorScheme
                                      .primary
                                      .withValues(alpha: 0.12)
                                  : Theme.of(ctx)
                                      .colorScheme
                                      .onSurface
                                      .withValues(alpha: 0.05),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        acc.name,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 14,
                                        ),
                                      ),
                                      Text(
                                        '${acc.bankName} • ${acc.identifier}',
                                        style:
                                            Theme.of(ctx).textTheme.bodySmall,
                                      ),
                                    ],
                                  ),
                                ),
                                CupertinoButton(
                                  padding: EdgeInsets.zero,
                                  minimumSize: const Size(30, 30),
                                  onPressed: () {
                                    HapticFeedback.selectionClick();
                                    setModalState(() {
                                      editingId = acc.id;
                                      nameCtrl.text = acc.name;
                                      bankCtrl.text = acc.bankName;
                                      idCtrl.text = acc.identifier;
                                    });
                                  },
                                  child: Icon(
                                    CupertinoIcons.pencil,
                                    size: 17,
                                    color: Theme.of(ctx).colorScheme.primary,
                                  ),
                                ),
                                CupertinoButton(
                                  padding: EdgeInsets.zero,
                                  minimumSize: const Size(30, 30),
                                  onPressed: () {
                                    if (editingId == acc.id) {
                                      setModalState(() {
                                        editingId = null;
                                        nameCtrl.clear();
                                        idCtrl.clear();
                                      });
                                    }
                                    ctx
                                        .read<GeebyCubit>()
                                        .deleteUserAccount(acc.id);
                                  },
                                  child: const Icon(
                                    CupertinoIcons.trash,
                                    size: 17,
                                    color: GeebyColors.expenseDark,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    TextField(
                      controller: nameCtrl,
                      decoration: InputDecoration(
                        labelText: en
                            ? 'Account Name (e.g. Banque Misr)'
                            : 'اسم الحساب (مثلاً: بنك مصر)',
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: bankCtrl,
                            decoration: InputDecoration(
                              labelText:
                                  en ? 'Bank / Wallet' : 'البنك / المحفظة',
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: idCtrl,
                            decoration: InputDecoration(
                              labelText: en
                                  ? 'InstaPay / Last 4 digits'
                                  : 'عنوان InstaPay / آخر 4 أرقام',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    GeebyPrimaryButton(
                      label: editingId != null
                          ? (en ? 'Save Account Changes' : 'حفظ تعديل الحساب')
                          : (en ? 'Add Account' : 'إضافة الحساب'),
                      onPressed: () {
                        if (nameCtrl.text.trim().isEmpty ||
                            idCtrl.text.trim().isEmpty) {
                          return;
                        }
                        if (editingId != null) {
                          ctx.read<GeebyCubit>().updateUserAccount(
                                id: editingId!,
                                name: nameCtrl.text.trim(),
                                bankName: bankCtrl.text.trim(),
                                identifier: idCtrl.text.trim(),
                              );
                          setModalState(() => editingId = null);
                        } else {
                          ctx.read<GeebyCubit>().addUserAccount(
                                name: nameCtrl.text.trim(),
                                bankName: bankCtrl.text.trim(),
                                identifier: idCtrl.text.trim(),
                              );
                        }
                        nameCtrl.clear();
                        idCtrl.clear();
                      },
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  // ── Sheet 3: Billing Cycle & Monthly Budget ──
  void _openBudgetCycleSheet(BuildContext context) {
    showGeebyGlassSheet<void>(
      context: context,
      builder: (sheetCtx) => BlocProvider.value(
        value: context.read<GeebyCubit>(),
        child: BlocBuilder<GeebyCubit, GeebyState>(
          builder: (ctx, state) {
            final en = GeebyStrings.of(ctx).isEnglish;
            return LiquidGlassSheetContainer(
              title: en ? 'Budget & Billing Cycle' : 'دورة الشهر والميزانية',
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  GeebyCupertinoSliderRow(
                    label: en ? 'Salary Day' : 'بداية الشهر (يوم المرتب)',
                    valueLabel: en
                        ? 'Day ${state.billingCycleStartDay}'
                        : 'يوم ${state.billingCycleStartDay}',
                    value: state.billingCycleStartDay.toDouble(),
                    min: 1,
                    max: 28,
                    divisions: 27,
                    onChanged: (v) =>
                        ctx.read<GeebyCubit>().setBillingCycleDay(v.round()),
                  ),
                  GeebyCupertinoSliderRow(
                    label: en ? 'Monthly Budget' : 'الميزانية الشهرية',
                    valueLabel: formatMoney(
                      state.monthlyBudget,
                      isEnglish: en,
                    ),
                    value: state.monthlyBudget.clamp(3000, 60000),
                    min: 3000,
                    max: 60000,
                    divisions: 57,
                    onChanged: (v) =>
                        ctx.read<GeebyCubit>().setMonthlyBudget(v),
                  ),
                  const SizedBox(height: 12),
                  GeebyPrimaryButton(
                    label: en ? 'Done' : 'تم',
                    onPressed: () => Navigator.pop(sheetCtx),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  // ── Sheet 4: Multi-Currency FX Rates Editor ──
  void _openFxRatesSheet(BuildContext context) {
    final currencies = ['USD', 'EUR', 'SAR', 'AED', 'GBP'];
    showGeebyGlassSheet<void>(
      context: context,
      builder: (sheetCtx) => BlocProvider.value(
        value: context.read<GeebyCubit>(),
        child: BlocBuilder<GeebyCubit, GeebyState>(
          builder: (ctx, state) {
            final en = GeebyStrings.of(ctx).isEnglish;
            return LiquidGlassSheetContainer(
              title: en
                  ? 'Foreign Currency Rates (FX)'
                  : 'أسعار تحويل العملات للجنيه (FX)',
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    en
                        ? 'Used to convert foreign-currency transactions (like Netflix or Apple) into EGP automatically.'
                        : 'تُستخدم لتحويل أي معاملة بعملة أجنبية (زي Netflix أو Apple) تلقائياً للجنيه المصري في إجمالي الشهر.',
                    style: Theme.of(ctx).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 14),
                  ...currencies.map((code) {
                    final rate = state.fxRates[code] ?? 1.0;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: Theme.of(ctx)
                              .colorScheme
                              .onSurface
                              .withValues(alpha: 0.05),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          children: [
                            Text(
                              '1 $code',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 14.5,
                              ),
                            ),
                            const Spacer(),
                            Text(
                              '= ${rate.toStringAsFixed(2)} ج.م',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: Theme.of(ctx).colorScheme.primary,
                              ),
                            ),
                            const SizedBox(width: 8),
                            CupertinoButton(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              minimumSize: const Size(0, 28),
                              color: Theme.of(ctx)
                                  .colorScheme
                                  .primary
                                  .withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(10),
                              onPressed: () =>
                                  _editSingleFxRate(ctx, code, rate),
                              child: Text(
                                'تعديل',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: Theme.of(ctx).colorScheme.primary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  void _editSingleFxRate(BuildContext context, String code, double current) {
    final ctrl = TextEditingController(text: current.toStringAsFixed(2));
    showCupertinoDialog<void>(
      context: context,
      builder: (dialogCtx) => CupertinoAlertDialog(
        title: Text('سعر صرف $code بالجنيه'),
        content: Padding(
          padding: const EdgeInsets.only(top: 12),
          child: CupertinoTextField(
            controller: ctrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            placeholder: 'مثلاً: 50.00',
          ),
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text('إلغاء'),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () {
              final val = double.tryParse(
                    ArabicNormalizer.normalize(ctrl.text)
                        .replaceAll(',', '')
                        .trim(),
                  ) ??
                  0;
              if (val > 0) {
                context.read<GeebyCubit>().updateFxRate(code, val);
              }
              Navigator.pop(dialogCtx);
            },
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
  }

  // ── Sheet 5: iPhone Shortcuts Animated Video Guide ──
  void _openIosShortcutsSheet(BuildContext context, Color accent) {
    showGeebyGlassSheet<void>(
      context: context,
      builder: (_) => const ShortcutsVideoGuideSheet(),
    );
  }
}

class _EditorialSettingsRow extends StatelessWidget {
  const _EditorialSettingsRow({
    required this.title,
    required this.onTap,
    this.subtitle,
    this.trailing,
    this.showChevron = true,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;
  final bool showChevron;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      color: GeebyColors.ink(isDark),
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      style: TextStyle(
                        fontSize: 12,
                        color: GeebyColors.muted(isDark),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: 10),
              trailing!,
            ],
            if (showChevron) ...[
              const SizedBox(width: 6),
              Icon(
                GeebyStrings.of(context).forwardChevron,
                size: 14,
                color: GeebyColors.muted(isDark).withValues(alpha: 0.7),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _EditorialToggleRow extends StatelessWidget {
  const _EditorialToggleRow({
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
  });

  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    color: GeebyColors.ink(isDark),
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    style: TextStyle(
                      fontSize: 12,
                      color: GeebyColors.muted(isDark),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 10),
          CupertinoSwitch(
            value: value,
            activeTrackColor: GeebyColors.terra(isDark),
            onChanged: (v) {
              HapticFeedback.selectionClick();
              onChanged(v);
            },
          ),
        ],
      ),
    );
  }
}

class _FinanceToolCard extends StatelessWidget {
  const _FinanceToolCard({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: GeebyColors.card(isDark),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: GeebyColors.border(isDark)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 21, color: iconColor),
            const SizedBox(height: 10),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: GeebyColors.ink(isDark),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
