part of '../onboarding_screen.dart';

extension _OnboardingSteps on _OnboardingScreenState {
  Widget _buildWelcomeStep(BuildContext context, bool isDark, bool en) {
    final terra = GeebyColors.terra(isDark);
    final cobalt = GeebyColors.cobalt(isDark);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 26, 20, 16),
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: GeebyColors.border(isDark),
                width: 1.0,
              ),
              boxShadow: [
                BoxShadow(
                  color: GeebyColors.emeraldDeep
                      .withValues(alpha: isDark ? 0.25 : 0.06),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(17),
              child: Image.asset(
                'assets/icon/geeby_icon.png',
                width: 68,
                height: 68,
                fit: BoxFit.cover,
              ),
            ),
          ).animate().fadeIn(duration: 320.ms).slideY(begin: 0.06),
          const SizedBox(height: 18),
          Text(
            en ? 'GEEBY • جَيْبي' : 'جَيْبي • GEEBY',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              letterSpacing: en ? 1.1 : 0,
              color: terra,
            ),
          ).animate().fadeIn(delay: 50.ms),
          const SizedBox(height: 8),
          Text(
            en
                ? 'A calm Egyptian ledger,\nkept solely on your phone.'
                : 'دفتر مصاريفك المصري الهادئ،\nمحفوظ على موبايلك فقط.',
            style: GeebyTypography.serif(
              size: 29,
              weight: FontWeight.w700,
              color: GeebyColors.ink(isDark),
              height: 1.24,
            ),
          ).animate().fadeIn(delay: 80.ms).slideY(begin: 0.05),
          const SizedBox(height: 10),
          Text(
            en
                ? 'No bank credentials. No cloud sync. Parses CIB, Banque Misr, NBE, QNB, and InstaPay alerts locally.'
                : 'بدون كلمات سر بنكية وبدون سيرفرات. يقرأ إشعارات CIB وبنك مصر والأهلي وQNB وInstaPay محلياً.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: GeebyColors.muted(isDark),
                  height: 1.5,
                ),
          ).animate().fadeIn(delay: 120.ms),
          const SizedBox(height: 20),

          // Local Parsers strip (1:1 Cairo Paper)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
            decoration: BoxDecoration(
              color: GeebyColors.card(isDark),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: GeebyColors.border(isDark)),
            ),
            child: Row(
              children: [
                Text(
                  en ? 'Local Parsers' : 'محلّل محلي',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: GeebyColors.muted(isDark),
                  ),
                ),
                const Spacer(),
                Text(
                  'CIB • BM • NBE • InstaPay',
                  style: GeebyTypography.mono(
                    size: 11.5,
                    weight: FontWeight.w600,
                    color: terra,
                  ),
                ),
              ],
            ),
          ).animate().fadeIn(delay: 150.ms).slideY(begin: 0.04),
          const SizedBox(height: 16),

          // Unified clean grouped pillars card
          GeebyGroupedSection(
            children: [
              _EditorialPillarRow(
                icon: CupertinoIcons.chat_bubble_text_fill,
                iconBg: GeebyColors.terraTint(isDark),
                iconColor: terra,
                title: en
                    ? 'Auto-capture InstaPay & Banks'
                    : 'التقاط ذكي لـ InstaPay والبنوك',
                subtitle: en
                    ? 'Extracts amount, merchant, and category automatically.'
                    : 'يقرأ المبلغ والتاجر والفئة تلقائياً بدون إدخال ممل.',
              ),
              _EditorialPillarRow(
                icon: CupertinoIcons.arrow_right_arrow_left,
                iconBg: GeebyColors.cobaltTint(isDark),
                iconColor: cobalt,
                title: en
                    ? 'Excludes Self-Transfers'
                    : 'فصل التحويلات الداخلية تلقائياً',
                subtitle: en
                    ? 'Moving money between your own cards never inflates spend.'
                    : 'التحويل بين حساباتك لا يُحسب ضمن مصاريف الشهر.',
              ),
              _EditorialPillarRow(
                icon: CupertinoIcons.lock_shield_fill,
                iconBg: GeebyColors.amberTint(isDark),
                iconColor: GeebyColors.amber(isDark),
                title: en ? '100% On-Device Privacy' : 'خصوصية 100% على جهازك',
                subtitle: en
                    ? 'Zero servers, zero ads. Your ledger stays in your pocket.'
                    : 'بدون ربط بنكي وبدون سيرفرات خارجية، بياناتك ملكك.',
              ),
            ],
          ).animate().fadeIn(delay: 200.ms).slideY(begin: 0.04),
        ],
      ),
    );
  }

  // ── Step 2: Live Budget Card Preview + Salary Day ──
  Widget _buildBudgetStep(BuildContext context, bool isDark, bool en) {
    final days = [1, 5, 10, 15, 25, 28];
    final terra = GeebyColors.terra(isDark);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            en ? 'BUDGET & CYCLE' : 'الميزانية ودورة الشهر',
            style: GeebyTypography.sectionLabel(isDark, isEnglish: en).copyWith(
              color: terra,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            en ? 'Set your monthly pace' : 'اضبط دورتك الشهرية',
            style: GeebyTypography.serif(
              size: 27,
              weight: FontWeight.w700,
              color: GeebyColors.ink(isDark),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            en
                ? 'Choose your salary day and monthly budget cap. You can change them anytime.'
                : 'اختار يوم نزول المرتب وسقف مصاريفك التقريبي، وتقدر تعدلهم في أي وقت.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: GeebyColors.muted(isDark),
                ),
          ),
          const SizedBox(height: 18),

          // Live Cairo Paper Preview Card
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              color: GeebyColors.card(isDark),
              border: Border.all(
                color: GeebyColors.border(isDark),
                width: 1.0,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      en ? 'MONTHLY CAP' : 'ميزانية الشهر المقترحة',
                      style: GeebyTypography.sectionLabel(
                        isDark,
                        isEnglish: en,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: GeebyColors.terraTint(isDark),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        en
                            ? 'Day $_selectedCycleDay'
                            : 'يوم $_selectedCycleDay',
                        style: GeebyTypography.mono(
                          size: 11,
                          weight: FontWeight.w600,
                          color: terra,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                AnimatedAmountText(
                  amount: _selectedBudget,
                  style: GeebyTypography.serif(
                    size: 34,
                    weight: FontWeight.w700,
                    color: GeebyColors.ink(isDark),
                  ),
                ),
              ],
            ),
          ).animate().fadeIn(duration: 340.ms).slideY(begin: 0.04),
          const SizedBox(height: 20),

          Text(
            en ? 'SALARY DAY' : 'يوم بداية الشهر (المرتب)',
            style: GeebyTypography.sectionLabel(isDark, isEnglish: en),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: days.map((d) {
              return GeebyPillChip(
                label: en ? 'Day $d' : 'يوم $d',
                selected: _selectedCycleDay == d,
                onTap: () => _refresh(() => _selectedCycleDay = d),
              );
            }).toList(),
          ),
          const SizedBox(height: 20),

          GeebyGroupedSection(
            children: [
              GeebyCupertinoSliderRow(
                label: en ? 'Monthly Budget' : 'الميزانية الشهرية',
                valueLabel: formatMoney(_selectedBudget, isEnglish: en),
                value: _selectedBudget,
                min: 3000,
                max: 60000,
                divisions: 57,
                onChanged: (v) => _refresh(() => _selectedBudget = v),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── Step 3: Optional InstaPay / Own Account for Smart Self-Transfer Detection ──
  Widget _buildAccountStep(BuildContext context, bool isDark, bool en) {
    final cobalt = GeebyColors.cobalt(isDark);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: GeebyColors.cobaltTint(isDark),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: cobalt.withValues(alpha: 0.25),
              ),
            ),
            child: Icon(
              CupertinoIcons.arrow_right_arrow_left,
              size: 24,
              color: cobalt,
            ),
          ),
          const SizedBox(height: 18),
          Text(
            en ? 'SELF-TRANSFER PROTECTION' : 'فصل التحويلات الداخلية',
            style: GeebyTypography.sectionLabel(isDark, isEnglish: en).copyWith(
              color: cobalt,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            en
                ? 'Add your InstaPay address'
                : 'عرّفنا بعنوان InstaPay بتاعك',
            style: GeebyTypography.serif(
              size: 26,
              weight: FontWeight.w700,
              color: GeebyColors.ink(isDark),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            en
                ? 'Optional: when you transfer between your own accounts, Geeby marks it as a self-transfer so it never inflates spending.'
                : 'خطوة اختيارية ذكية: لما تحوّل لنفسك بين حساباتك، جَيْبي هيعرف فوراً إنه "تحويل داخلي" ومش هيحسبه ضمن مصاريفك.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: GeebyColors.muted(isDark),
                  height: 1.5,
                ),
          ),
          const SizedBox(height: 22),
          LiquidGlassCard(
            borderRadius: 20,
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _ipaCtrl,
                  decoration: InputDecoration(
                    labelText: en
                        ? 'InstaPay IPA or last 4 card digits'
                        : 'عنوان InstaPay أو آخر 4 أرقام من كارتك',
                    hintText: en
                        ? 'e.g. khaled@instapay'
                        : 'مثلاً: khaled@instapay',
                    prefixIcon: const Icon(
                      CupertinoIcons.creditcard_fill,
                      size: 18,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  en
                      ? 'You can leave this empty for now and add multiple accounts anytime in Settings.'
                      : 'تقدر تسيبها فاضية دلوقتي وتضيف أكتر من حساب لاحقاً من الإعدادات.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: GeebyColors.muted(isDark),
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
  Widget _buildSyncStep(BuildContext context, bool isDark, bool en) {
    final isAndroid = Platform.isAndroid;
    final terra = GeebyColors.terra(isDark);
    final sage = GeebyColors.sage(isDark);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 16),
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: GeebyColors.terraTint(isDark),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: terra.withValues(alpha: 0.25),
              ),
            ),
            child: Icon(
              isAndroid
                  ? CupertinoIcons.bell_fill
                  : CupertinoIcons.bolt_circle_fill,
              size: 25,
              color: terra,
            ),
          ),
          const SizedBox(height: 18),
          Text(
            en ? 'AUTOMATIC CAPTURE' : 'الالتقاط التلقائي',
            style: GeebyTypography.sectionLabel(isDark, isEnglish: en).copyWith(
              color: terra,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            isAndroid
                ? (en
                    ? 'Enable Auto-Capture on Android'
                    : 'فعّل الالتقاط التلقائي (Android)')
                : (en
                    ? 'Ready on iPhone in two ways'
                    : 'جاهز على iPhone بأسرع طريقتين'),
            style: GeebyTypography.serif(
              size: 25,
              weight: FontWeight.w700,
              color: GeebyColors.ink(isDark),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            isAndroid
                ? (en
                    ? 'Geeby listens only to Egyptian bank and InstaPay notifications and never reads personal chats.'
                    : 'جَيْبي بيراقب إشعارات InstaPay والبنوك المصرية فقط ومش بيقرأ أي محادثات أو تطبيقات شخصية.')
                : (en
                    ? 'Log entries in one tap via the Smart Clipboard bar or automate them silently with Apple Shortcuts.'
                    : 'سجّل معاملاتك في ثانية عبر شريط الحافظة الذكي أو أتمتة Apple Shortcuts في الخلفية.'),
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: GeebyColors.muted(isDark),
                  height: 1.5,
                ),
          ),
          const SizedBox(height: 20),
          if (isAndroid) ...[
            GeebyGroupedSection(
              children: [
                CupertinoListTile(
                  leading: Icon(CupertinoIcons.bell_circle_fill, color: terra),
                  title: Text(
                    en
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
                  leading: Icon(
                    CupertinoIcons.bolt_fill,
                    color: GeebyColors.amber(isDark),
                  ),
                  title: Text(
                    en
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
            _VideoGuideCta(
              label: en
                  ? 'Watch 15s Android Setup Guide'
                  : 'شاهد فيديو شرح التفعيل على Android (15 ثانية)',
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
            ),
          ] else ...[
            GeebyGroupedSection(
              children: [
                _EditorialPillarRow(
                  icon: CupertinoIcons.doc_on_clipboard_fill,
                  iconBg: GeebyColors.terraTint(isDark),
                  iconColor: terra,
                  title: en
                      ? 'Auto Clipboard Banner'
                      : 'شريط الحافظة الذكي (Auto Clipboard)',
                  subtitle: en
                      ? 'Copy any bank or InstaPay SMS and open Geeby to log it in one tap.'
                      : 'انسخ أي رسالة بنك أو InstaPay وافتح جَيْبي لتسجيلها بضغطة واحدة.',
                ),
                _EditorialPillarRow(
                  icon: CupertinoIcons.bolt_fill,
                  iconBg: GeebyColors.sageTint(isDark),
                  iconColor: sage,
                  title: 'Apple Shortcuts Automation',
                  subtitle: en
                      ? 'Use the built-in "Log transaction in Geeby" action for automatic background logging.'
                      : 'إجراء "تسجيل معاملة في جَيْبي" جاهز داخل Shortcuts للتسجيل التلقائي في الخلفية.',
                ),
              ],
            ),
            const SizedBox(height: 14),
            _VideoGuideCta(
              label: en
                  ? 'Watch 15s iOS Shortcuts Guide'
                  : 'شاهد فيديو الشرح التفاعلي (15 ثانية)',
              onTap: () {
                HapticFeedback.lightImpact();
                showGeebyGlassSheet<void>(
                  context: context,
                  builder: (_) => const ShortcutsVideoGuideSheet(),
                );
              },
            ),
          ],
        ],
      ),
    );
  }

}
