import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/l10n/geeby_strings.dart';
import '../../core/theme/geeby_theme.dart';
import '../../core/widgets/calm_animated_widgets.dart';
import '../../core/widgets/ios_selection_widgets.dart';
import '../../core/widgets/liquid_glass_widgets.dart';
import '../settings/android_video_guide.dart';
import '../settings/shortcuts_video_guide.dart';
import '../transactions/cubit/geeby_cubit.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pageController = PageController();
  final _ipaCtrl = TextEditingController();
  int _step = 0;
  int _selectedCycleDay = 1;
  double _selectedBudget = 15000;

  static const _totalSteps = 4;

  @override
  void dispose() {
    _pageController.dispose();
    _ipaCtrl.dispose();
    super.dispose();
  }

  Future<void> _goTo(int nextStep) async {
    HapticFeedback.selectionClick();
    setState(() => _step = nextStep);
    await _pageController.animateToPage(
      nextStep,
      duration: const Duration(milliseconds: 440),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _finish() async {
    HapticFeedback.lightImpact();
    final cubit = context.read<GeebyCubit>();
    await cubit.setBillingCycleDay(_selectedCycleDay);
    await cubit.setMonthlyBudget(_selectedBudget);

    final ipa = _ipaCtrl.text.trim();
    if (ipa.isNotEmpty) {
      await cubit.addUserAccount(
        name: 'حسابي الأساسي',
        bankName: ipa.contains('@') ? 'InstaPay' : 'بنك',
        identifier: ipa,
      );
    }

    await cubit.completeOnboarding();
    if (mounted && Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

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
          child: Column(
            children: [
              // Top bar: Back button + animated segmented progress + Skip
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
                child: Row(
                  children: [
                    if (_step > 0)
                      LiquidGlassCircleButton(
                        icon: s.backChevron,
                        size: 36,
                        iconSize: 16,
                        onTap: () => _goTo(_step - 1),
                      )
                    else
                      const SizedBox(width: 36),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Row(
                        children: List.generate(_totalSteps, (i) {
                          final active = i <= _step;
                          return Expanded(
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 320),
                              curve: Curves.easeOutCubic,
                              height: 4.5,
                              margin: const EdgeInsets.symmetric(horizontal: 3),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(99),
                                color: active
                                    ? (isDark
                                        ? GeebyColors.mintGlow
                                        : GeebyColors.emeraldDeep)
                                    : Theme.of(context)
                                        .colorScheme
                                        .onSurface
                                        .withValues(alpha: 0.12),
                              ),
                            ),
                          );
                        }),
                      ),
                    ),
                    const SizedBox(width: 12),
                    if (_step < _totalSteps - 1)
                      CupertinoButton(
                        padding: EdgeInsets.zero,
                        minimumSize: const Size(36, 32),
                        onPressed: _finish,
                        child: Text(
                          en ? 'Skip' : 'تخطي',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Theme.of(context)
                                .colorScheme
                                .onSurface
                                .withValues(alpha: 0.55),
                          ),
                        ),
                      )
                    else
                      const SizedBox(width: 36),
                  ],
                ),
              ),

              Expanded(
                child: PageView(
                  controller: _pageController,
                  physics: const NeverScrollableScrollPhysics(),
                  children: [
                    _buildWelcomeStep(context, accent),
                    _buildBudgetStep(context, accent),
                    _buildAccountStep(context, accent),
                    _buildSyncStep(context, accent),
                  ],
                ),
              ),

              Padding(
                padding: const EdgeInsets.fromLTRB(22, 8, 22, 22),
                child: GeebyPrimaryButton(
                  label: _step < _totalSteps - 1
                      ? (en ? 'Continue' : 'متابعة')
                      : (en ? 'Start Using Geeby' : 'ابدأ استخدام جيبي الآن'),
                  icon: _step == _totalSteps - 1
                      ? CupertinoIcons.sparkles
                      : null,
                  onPressed: () {
                    if (_step < _totalSteps - 1) {
                      _goTo(_step + 1);
                    } else {
                      _finish();
                    }
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Step 1: Welcome & Core Value Pillars (Stitch 1:1) ──
  Widget _buildWelcomeStep(BuildContext context, Color accent) {
    final en = GeebyStrings.of(context).isEnglish;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isDark
                        ? GeebyColors.darkBorder
                        : GeebyColors.lightBorder,
                    width: 1.0,
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(13),
                  child: Image.asset(
                    'assets/icon/geeby_icon.png',
                    width: 46,
                    height: 46,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                en ? 'Geeby • جيبي' : 'جيبي • Geeby',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
              ),
            ],
          ).animate().fadeIn(duration: 320.ms),
          const SizedBox(height: 18),
          Text(
            en
                ? 'Your money, tracked\nquietly on your phone.'
                : 'مصاريفك تحت السيطرة\nبهدوء ومن غير مجهود.',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  height: 1.25,
                ),
          ).animate().fadeIn(delay: 80.ms).slideY(begin: 0.06, end: 0),
          const SizedBox(height: 8),
          Text(
            en
                ? 'Built for Egyptian banking and InstaPay without cloud accounts or bank logins.'
                : 'مصمم للبنوك المصرية وInstaPay بدون حسابات سحابية أو كلمات سر بنكية.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.60),
                ),
          ).animate().fadeIn(delay: 130.ms),
          const SizedBox(height: 22),
          _FeatureHighlightRow(
            icon: CupertinoIcons.chat_bubble_text_fill,
            color: accent,
            title: en
                ? 'Auto-capture InstaPay & Banks'
                : 'التقاط ذكي لـ InstaPay والبنوك المصرية',
            subtitle: en
                ? 'Reads CIB, Banque Misr, NBE, QNB, and InstaPay alerts in Arabic or English.'
                : 'يقرأ المبلغ والتاجر والفئة تلقائياً بدون إدخال ممل.',
          ).animate().fadeIn(delay: 180.ms).slideY(begin: 0.06, end: 0),
          const SizedBox(height: 12),
          _FeatureHighlightRow(
            icon: CupertinoIcons.arrow_right_arrow_left,
            color: GeebyColors.selfTransferDark,
            title: en
                ? 'Auto-exclude Self-Transfers'
                : 'فصل التحويلات الداخلية تلقائياً',
            subtitle: en
                ? 'Moving money between your own cards never inflates monthly spending.'
                : 'التحويل بين حساباتك أو شحن محفظتك لا يُحسب صرفاً.',
          ).animate().fadeIn(delay: 240.ms).slideY(begin: 0.06, end: 0),
          const SizedBox(height: 12),
          _FeatureHighlightRow(
            icon: CupertinoIcons.lock_shield_fill,
            color: isDark ? Colors.white : GeebyColors.emeraldDeep,
            title: en ? '100% Local Privacy' : 'خصوصية 100% على جهازك فقط',
            subtitle: en
                ? 'Everything stays in your encrypted device vault. Zero servers, zero ads.'
                : 'بدون ربط بنكي وبدون سيرفرات خارجية — بياناتك ملكك.',
          ).animate().fadeIn(delay: 300.ms).slideY(begin: 0.06, end: 0),
        ],
      ),
    );
  }

  // ── Step 2: Live Budget Card Preview + Salary Day ──
  Widget _buildBudgetStep(BuildContext context, Color accent) {
    final days = [1, 5, 10, 15, 25, 28];

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(22, 16, 22, 16),
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'اضبط دورتك الشهرية',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontSize: 25,
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 6),
          Text(
            'اختار يوم نزول المرتب وسقف مصاريفك التقريبي — وتقدر تعدلهم في أي وقت.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontSize: 13.5,
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.65),
                ),
          ),
          const SizedBox(height: 18),

          // Live Obsidian Preview Card (Stitch style)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              color: GeebyColors.emeraldDeep,
              border: Border.all(
                color: const Color(0xFF2D303D),
                width: 0.9,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'ميزانية الشهر المقترحة',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.78),
                    fontSize: 12.5,
                  ),
                ),
                const SizedBox(height: 6),
                AnimatedAmountText(
                  amount: _selectedBudget,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 32,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    'بداية كل دورة: يوم $_selectedCycleDay في الشهر',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ).animate().fadeIn(duration: 360.ms).slideY(begin: 0.05),
          const SizedBox(height: 20),

          Text(
            'يوم بداية الشهر (المرتب)',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: days.map((d) {
              return GeebyPillChip(
                label: 'يوم $d',
                selected: _selectedCycleDay == d,
                onTap: () => setState(() => _selectedCycleDay = d),
              );
            }).toList(),
          ),
          const SizedBox(height: 20),

          GeebyGroupedSection(
            children: [
              GeebyCupertinoSliderRow(
                label: 'الميزانية الشهرية',
                valueLabel: '${_selectedBudget.toStringAsFixed(0)} ج.م',
                value: _selectedBudget,
                min: 3000,
                max: 60000,
                divisions: 57,
                onChanged: (v) => setState(() => _selectedBudget = v),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── Step 3: Optional InstaPay / Own Account for Smart Self-Transfer Detection ──
  Widget _buildAccountStep(BuildContext context, Color accent) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(22, 24, 22, 16),
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: GeebyColors.selfTransferDark.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Icon(
              CupertinoIcons.arrow_right_arrow_left,
              size: 26,
              color: GeebyColors.selfTransferDark,
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'عرّفنا بعنوان InstaPay بتاعك',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            'خطوة اختيارية ذكية: لما تحوّل لنفسك بين حساباتك، جيبي هيعرف فوراً إنه "تحويل داخلي" ومش هيحسبه ضمن مصاريفك.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.68),
                ),
          ),
          const SizedBox(height: 22),
          LiquidGlassCard(
            borderRadius: 22,
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _ipaCtrl,
                  decoration: const InputDecoration(
                    labelText: 'عنوان InstaPay أو آخر 4 أرقام من كارتك',
                    hintText: 'مثلاً: khaled@instapay',
                    prefixIcon: Icon(CupertinoIcons.creditcard_fill, size: 18),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'تقدر تسيبها فاضية دلوقتي وتضيف أكتر من حساب لاحقاً من الإعدادات.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withValues(alpha: 0.55),
                      ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Step 4: Platform Smart Sync Setup ──
  Widget _buildSyncStep(BuildContext context, Color accent) {
    final isAndroid = Platform.isAndroid;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(22, 20, 22, 16),
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Icon(
              isAndroid
                  ? CupertinoIcons.bell_fill
                  : CupertinoIcons.bolt_circle_fill,
              size: 28,
              color: accent,
            ),
          ),
          const SizedBox(height: 18),
          Text(
            isAndroid
                ? 'فعّل الالتقاط التلقائي (Android)'
                : 'جاهز على iPhone بأسرع طريقتين',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontSize: 23,
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            isAndroid
                ? 'جيبي بيراقب إشعارات InstaPay والبنوك المصرية فقط — ومش بيقرأ أي محادثات أو تطبيقات شخصية.'
                : 'سجّل معاملاتك في ثانية عبر شريط الحافظة الذكي أو أتمتة Apple Shortcuts في الخلفية.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.7),
                ),
          ),
          const SizedBox(height: 20),
          if (isAndroid) ...[
            GeebyGroupedSection(
              children: [
                CupertinoListTile(
                  leading: Icon(CupertinoIcons.bell_circle_fill, color: accent),
                  title: Text(
                    GeebyStrings.of(context).isEnglish
                        ? 'Enable Bank Notification Access'
                        : 'تفعيل إذن قراءة إشعارات البنوك',
                  ),
                  trailing: Icon(
                    GeebyStrings.of(context).forwardChevron,
                    size: 15,
                  ),
                  onTap: () =>
                      context.read<GeebyCubit>().openNotificationSettings(),
                ),
                CupertinoListTile(
                  leading: const Icon(
                    CupertinoIcons.bolt_fill,
                    color: GeebyColors.sandGold,
                  ),
                  title: Text(
                    GeebyStrings.of(context).isEnglish
                        ? 'Disable Battery Optimization'
                        : 'استثناء من توفير البطارية',
                  ),
                  trailing: Icon(
                    GeebyStrings.of(context).forwardChevron,
                    size: 15,
                  ),
                  onTap: () =>
                      context.read<GeebyCubit>().openBatterySettings(),
                ),
              ],
            ),
            const SizedBox(height: 14),
            GestureDetector(
              onTap: () {
                HapticFeedback.lightImpact();
                showGeebyGlassSheet<void>(
                  context: context,
                  builder: (_) => BlocProvider.value(
                    value: context.read<GeebyCubit>(),
                    child: const AndroidSetupVideoGuideSheet(),
                  ),
                );
              },
              child: Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: accent.withValues(alpha: 0.28),
                    width: 0.8,
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      CupertinoIcons.play_circle_fill,
                      size: 20,
                      color: accent,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'شاهد فيديو شرح التفعيل على Android (15 ثانية)',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: accent,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ] else ...[
            _FeatureHighlightRow(
              icon: CupertinoIcons.doc_on_clipboard_fill,
              color: accent,
              title: 'شريط الحافظة الذكي (Auto Clipboard)',
              subtitle:
                  'انسخ أي رسالة بنك أو InstaPay وافتح جيبي لتظهرلك كبسولة الإضافة بضغطة واحدة.',
            ),
            const SizedBox(height: 10),
            const _FeatureHighlightRow(
              icon: CupertinoIcons.bolt_fill,
              color: GeebyColors.sandGold,
              title: 'Apple Shortcuts Automation',
              subtitle:
                  'إجراء "تسجيل معاملة في جيبي" جاهز داخل تطبيق Shortcuts للتسجيل التلقائي في الخلفية.',
            ),
            const SizedBox(height: 14),
            GestureDetector(
              onTap: () {
                HapticFeedback.lightImpact();
                showGeebyGlassSheet<void>(
                  context: context,
                  builder: (_) => const ShortcutsVideoGuideSheet(),
                );
              },
              child: Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: accent.withValues(alpha: 0.28),
                    width: 0.8,
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      CupertinoIcons.play_circle_fill,
                      size: 20,
                      color: accent,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'شاهد فيديو الشرح التفاعلي (15 ثانية)',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: accent,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _FeatureHighlightRow extends StatelessWidget {
  const _FeatureHighlightRow({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return LiquidGlassCard(
      borderRadius: 20,
      padding: const EdgeInsets.all(15),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(icon, size: 20, color: color),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: 12,
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withValues(alpha: 0.65),
                      ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
