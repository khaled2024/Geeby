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
import '../onboarding/onboarding_screen.dart';
import '../rules/smart_rules_screen.dart';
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
    final accent = isDark ? GeebyColors.mintGlow : GeebyColors.emeraldPrimary;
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
            // ── Clean Editorial Header ──
            Text(
              s.settingsTitle,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                  ),
            ).animate().fadeIn(duration: 300.ms).slideY(begin: -0.04),
            const SizedBox(height: 14),

            // ── Tailored Obsidian Metal Vault Card (R-01, R-12) ──
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                color: GeebyColors.emeraldDeep,
                border: Border.all(
                  color: const Color(0xFF2D303D),
                  width: 0.9,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: GeebyColors.obsidianSurface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: const Color(0xFF2D303D),
                        width: 0.8,
                      ),
                    ),
                    child: const Icon(
                      CupertinoIcons.shield_lefthalf_fill,
                      size: 22,
                      color: GeebyColors.incomeDark,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.vaultTitle,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          s.isEnglish
                              ? '${state.userAccounts.length} accounts • ${state.transactions.length} transactions'
                              : '${state.userAccounts.length} حساب • ${state.transactions.length} معاملة',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFFA8AABB),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: GeebyColors.obsidianSurface,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: const Color(0xFF2D303D),
                        width: 0.8,
                      ),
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
                                ? GeebyColors.incomeDark
                                : GeebyColors.reviewDark,
                          ),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          s.isEnglish ? 'Local only' : 'محلي فقط',
                          style: const TextStyle(
                            color: GeebyColors.incomeDark,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ).animate().fadeIn(delay: 40.ms, duration: 340.ms).slideY(begin: 0.04),
            const SizedBox(height: 18),

            // ── Section 1: Appearance & Typography ──
            GeebyGroupedSection(
              header: s.secAppearance,
              children: [
                _SettingsToggleRow(
                  icon: isDark
                      ? CupertinoIcons.moon_stars_fill
                      : CupertinoIcons.sun_max_fill,
                  iconBg: accent,
                  title: s.darkMode,
                  value: isDark,
                  onChanged: (_) => context.read<GeebyCubit>().toggleThemeMode(),
                ),
                _SettingsNavRow(
                  icon: CupertinoIcons.textformat,
                  iconBg: const Color(0xFF9B5DE5),
                  title: s.appFont,
                  valueText: state.fontFamily.label,
                  onTap: () => _openFontSheet(context, state.fontFamily),
                ),
                _SettingsNavRow(
                  icon: CupertinoIcons.globe,
                  iconBg: const Color(0xFF0096C7),
                  title: s.language,
                  valueText: state.localeCode == 'en' ? 'English' : 'العربية',
                  onTap: () => context.read<GeebyCubit>().setLocaleCode(
                        state.localeCode == 'en' ? 'ar' : 'en',
                      ),
                ),
              ],
            ).animate().fadeIn(delay: 80.ms, duration: 320.ms).slideY(begin: 0.04),
            const SizedBox(height: 18),

            // ── Section 2: Finance & Accounts ──
            GeebyGroupedSection(
              header: s.secFinance,
              children: [
                _SettingsNavRow(
                  icon: CupertinoIcons.creditcard_fill,
                  iconBg: GeebyColors.selfTransferDark,
                  title: s.myAccounts,
                  valueText: state.userAccounts.isEmpty
                      ? s.add
                      : '${state.userAccounts.length}',
                  onTap: () => _openAccountsSheet(context),
                ),
                _SettingsNavRow(
                  icon: CupertinoIcons.calendar_today,
                  iconBg: GeebyColors.sandGold,
                  title: s.billingAndBudget,
                  valueText:
                      '${s.day} ${state.billingCycleStartDay} • ${formatMoney(state.monthlyBudget, isEnglish: s.isEnglish)}',
                  onTap: () => _openBudgetCycleSheet(context),
                ),
                _SettingsNavRow(
                  icon: CupertinoIcons.money_dollar_circle_fill,
                  iconBg: const Color(0xFF18A979),
                  title: s.fxRates,
                  valueText:
                      'USD ${state.fxRates['USD']?.toStringAsFixed(0) ?? '50'}',
                  onTap: () => _openFxRatesSheet(context),
                ),
                _SettingsNavRow(
                  icon: CupertinoIcons.wand_stars,
                  iconBg: const Color(0xFF9B5DE5),
                  title: s.smartRules,
                  valueText: '${state.merchantRules.length}',
                  onTap: () {
                    Navigator.of(context).push(
                      CupertinoPageRoute<void>(
                        builder: (_) => BlocProvider.value(
                          value: context.read<GeebyCubit>(),
                          child: const SmartRulesScreen(),
                        ),
                      ),
                    );
                  },
                ),
              ],
            ).animate().fadeIn(delay: 120.ms, duration: 320.ms).slideY(begin: 0.04),
            const SizedBox(height: 18),

            // ── Section 3: Smart Sync ──
            GeebyGroupedSection(
              header: s.secSync,
              children: isAndroid
                  ? [
                      _SettingsNavRow(
                        icon: CupertinoIcons.bell_fill,
                        iconBg: accent,
                        title: s.isEnglish
                            ? 'Bank & InstaPay Notification Access'
                            : 'إذن إشعارات البنوك وInstaPay',
                        valueText: state.notificationAccessGranted
                            ? s.enabled
                            : s.enable,
                        valueColor: state.notificationAccessGranted
                            ? GeebyColors.incomeLight
                            : GeebyColors.reviewLight,
                        onTap: () => context
                            .read<GeebyCubit>()
                            .openNotificationSettings(),
                      ),
                      _SettingsNavRow(
                        icon: CupertinoIcons.bolt_fill,
                        iconBg: GeebyColors.sandGold,
                        title: s.isEnglish
                            ? 'Battery Optimization Exclusion'
                            : 'استثناء توفير البطارية',
                        valueText: state.batteryOptimizationIgnored
                            ? s.enabled
                            : s.enable,
                        valueColor: state.batteryOptimizationIgnored
                            ? GeebyColors.incomeLight
                            : GeebyColors.reviewLight,
                        onTap: () =>
                            context.read<GeebyCubit>().openBatterySettings(),
                      ),
                      _SettingsNavRow(
                        icon: CupertinoIcons.play_circle_fill,
                        iconBg: const Color(0xFF00B4D8),
                        title: s.isEnglish
                            ? 'Auto-Capture Video Guide'
                            : 'فيديو شرح التفعيل التلقائي',
                        valueText: '15s',
                        onTap: () => showGeebyGlassSheet<void>(
                          context: context,
                          builder: (_) => BlocProvider.value(
                            value: context.read<GeebyCubit>(),
                            child: const AndroidSetupVideoGuideSheet(),
                          ),
                        ),
                      ),
                    ]
                  : [
                      _SettingsNavRow(
                        icon: CupertinoIcons.bolt_circle_fill,
                        iconBg: const Color(0xFF00B4D8),
                        title: s.iosShortcutsGuide,
                        valueText: s.ready,
                        valueColor: GeebyColors.incomeLight,
                        onTap: () => _openIosShortcutsSheet(context, accent),
                      ),
                    ],
            ).animate().fadeIn(delay: 160.ms, duration: 320.ms).slideY(begin: 0.04),
            const SizedBox(height: 18),

            // ── Section 4: Security & Data ──
            GeebyGroupedSection(
              header: s.secSecurity,
              children: [
                _SettingsNavRow(
                  icon: CupertinoIcons.lock_shield_fill,
                  iconBg: GeebyColors.incomeLight,
                  title: s.faceIdBackup,
                  valueText: state.biometricLockEnabled
                      ? (s.isEnglish ? 'Locked' : 'مقفل')
                      : (s.isEnglish ? 'Manage' : 'إدارة'),
                  onTap: () {
                    Navigator.of(context).push(
                      CupertinoPageRoute<void>(
                        builder: (_) => BlocProvider.value(
                          value: context.read<GeebyCubit>(),
                          child: const SecurityBackupScreen(),
                        ),
                      ),
                    );
                  },
                ),
                _SettingsNavRow(
                  icon: CupertinoIcons.compass_fill,
                  iconBg: const Color(0xFF4F5BFF),
                  title: s.previewOnboarding,
                  onTap: () {
                    Navigator.of(context).push(
                      CupertinoPageRoute<void>(
                        builder: (_) => BlocProvider.value(
                          value: context.read<GeebyCubit>(),
                          child: const OnboardingScreen(),
                        ),
                      ),
                    );
                  },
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

  // ── Sheet 1: Live Font Picker ──
  void _openFontSheet(BuildContext context, GeebyFont current) {
    showGeebyGlassSheet<void>(
      context: context,
      builder: (sheetCtx) => BlocProvider.value(
        value: context.read<GeebyCubit>(),
        child: BlocBuilder<GeebyCubit, GeebyState>(
          buildWhen: (p, c) => p.fontFamily != c.fontFamily,
          builder: (ctx, state) {
            return LiquidGlassSheetContainer(
              title: 'اختيار خط التطبيق',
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
            return LiquidGlassSheetContainer(
              title: 'دورة الشهر والميزانية',
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  GeebyCupertinoSliderRow(
                    label: 'بداية الشهر (يوم المرتب)',
                    valueLabel: 'يوم ${state.billingCycleStartDay}',
                    value: state.billingCycleStartDay.toDouble(),
                    min: 1,
                    max: 28,
                    divisions: 27,
                    onChanged: (v) =>
                        ctx.read<GeebyCubit>().setBillingCycleDay(v.round()),
                  ),
                  GeebyCupertinoSliderRow(
                    label: 'الميزانية الشهرية',
                    valueLabel: '${state.monthlyBudget.toStringAsFixed(0)} ج.م',
                    value: state.monthlyBudget.clamp(3000, 60000),
                    min: 3000,
                    max: 60000,
                    divisions: 57,
                    onChanged: (v) =>
                        ctx.read<GeebyCubit>().setMonthlyBudget(v),
                  ),
                  const SizedBox(height: 12),
                  GeebyPrimaryButton(
                    label: 'تم',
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
            return LiquidGlassSheetContainer(
              title: 'أسعار تحويل العملات للجنيه (FX)',
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'تُستخدم لتحويل أي معاملة بعملة أجنبية (زي Netflix أو Apple) تلقائياً للجنيه المصري في إجمالي الشهر.',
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

class _SettingsNavRow extends StatelessWidget {
  const _SettingsNavRow({
    required this.icon,
    required this.iconBg,
    required this.title,
    required this.onTap,
    this.valueText,
    this.valueColor,
  });

  final IconData icon;
  final Color iconBg;
  final String title;
  final VoidCallback onTap;
  final String? valueText;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
        child: Row(
          children: [
            SizedBox(
              width: 28,
              height: 28,
              child: Icon(
                icon,
                size: 19,
                color: Theme.of(context)
                    .colorScheme
                    .onSurface
                    .withValues(alpha: 0.78),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (valueText != null) ...[
              Text(
                valueText!,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: valueColor ??
                      Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withValues(alpha: 0.50),
                ),
              ),
              const SizedBox(width: 6),
            ],
            Icon(
              GeebyStrings.of(context).forwardChevron,
              size: 14,
              color: Theme.of(context)
                  .colorScheme
                  .onSurface
                  .withValues(alpha: 0.32),
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingsToggleRow extends StatelessWidget {
  const _SettingsToggleRow({
    required this.icon,
    required this.iconBg,
    required this.title,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final Color iconBg;
  final String title;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 9),
      child: Row(
        children: [
          SizedBox(
            width: 28,
            height: 28,
            child: Icon(
              icon,
              size: 19,
              color: Theme.of(context)
                  .colorScheme
                  .onSurface
                  .withValues(alpha: 0.78),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          CupertinoSwitch(
            value: value,
            activeTrackColor: GeebyColors.emeraldPrimary,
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
