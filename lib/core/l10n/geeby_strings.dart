import 'package:flutter/cupertino.dart';

/// Complete bilingual (Arabic RTL / English LTR) strings & directional icon helper.
class GeebyStrings {
  const GeebyStrings(this.isEnglish);

  final bool isEnglish;

  static GeebyStrings of(BuildContext context) {
    final code = Localizations.localeOf(context).languageCode;
    return GeebyStrings(code == 'en');
  }

  String get localeTag => isEnglish ? 'en' : 'ar';

  // Direction-aware iOS chevrons (automatically mirror between RTL and LTR)
  IconData get forwardChevron =>
      isEnglish ? CupertinoIcons.chevron_right : CupertinoIcons.chevron_left;
  IconData get backChevron =>
      isEnglish ? CupertinoIcons.chevron_left : CupertinoIcons.chevron_right;

  // Brand & Navigation
  String get appName => isEnglish ? 'Geeby' : 'جَيْبي';
  String get navHome => isEnglish ? 'Home' : 'الرئيسية';
  String get navTransactions => isEnglish ? 'Activity' : 'المعاملات';
  String get navInsights => isEnglish ? 'Insights' : 'التحليلات';
  String get navSettings => isEnglish ? 'Settings' : 'الإعدادات';

  // Greetings
  String get goodMorning => isEnglish ? 'Good morning' : 'صباح الخير';
  String get goodAfternoon => isEnglish ? 'Good afternoon' : 'مساء النور';
  String get goodEvening => isEnglish ? 'Good evening' : 'مساء الخير';

  // Dashboard
  String get monthlyExpenses =>
      isEnglish ? 'Actual Monthly Spending' : 'مصروفات الشهر الفعلية';
  String get remaining => isEnglish ? 'Remaining' : 'المتبقي';
  String get budget => isEnglish ? 'Budget' : 'ميزانية';
  String get day => isEnglish ? 'Day' : 'يوم';
  String get safeTodayTitle =>
      isEnglish ? 'Safe to spend today' : 'المتاح تصرفه النهارده';
  String get daysLeft => isEnglish ? 'days left' : 'يوم متبقي';
  String get dailyAllowance => isEnglish ? 'Daily share' : 'حصة اليوم';
  String get spentToday => isEnglish ? 'Spent' : 'صرفت';
  String get income => isEnglish ? 'Income' : 'دخل';
  String get selfTransfers => isEnglish ? 'Self Transfers' : 'تحويلات داخلية';
  String get freeToSpend => isEnglish ? 'Free to Spend' : 'حر للصرف';
  String get recentTransactions =>
      isEnglish ? 'Recent Activity' : 'أحدث المعاملات';
  String get viewAll => isEnglish ? 'See all' : 'عرض الكل';
  String get emptySparklineHint => isEnglish
      ? 'Your monthly spending curve will appear here with your first transaction'
      : 'سيظهر منحنى صرفك الشهري هنا تلقائياً مع أول معاملة';
  String get startFirstTxTitle =>
      isEnglish ? 'Log your first transaction' : 'ابدأ بتسجيل أول معاملة';
  String get startFirstTxSub => isEnglish
      ? 'Paste a bank or InstaPay message, or tap Add Expense above'
      : 'الصق رسالة InstaPay أو البنك، أو اضغط "إضافة مصروف" فوق';

  // Quick Actions Rail
  String get actionPaste => isEnglish ? 'Paste SMS' : 'لصق رسالة';
  String get actionAdd => isEnglish ? 'Add' : 'إضافة مصروف';
  String get actionCommitments => isEnglish ? 'Bills' : 'الأقساط';
  String get actionBudgets => isEnglish ? 'Budgets' : 'الميزانيات';
  String get actionDebts => isEnglish ? 'Split' : 'ليك وعليك';
  String get actionSavings => isEnglish ? 'Goals' : 'الجمعيات';
  String get actionTrips => isEnglish ? 'Trips' : 'الرحلات';
  String get actionRules => isEnglish ? 'Rules' : 'القواعد';
  String get actionSecurity => isEnglish ? 'Security' : 'الأمان';

  // Review & Upcoming
  String needsReviewTitle(int count) => isEnglish
      ? '$count transaction(s) need review'
      : '$count عملية تحتاج مراجعة';
  String get needsReviewSub => isEnglish
      ? 'Tap to confirm the amount and include in this month'
      : 'اضغط لتأكيد المبلغ وإضافتها للشهر';
  String get upcomingCommitments =>
      isEnglish ? 'Upcoming Commitments' : 'الأقساط القادمة';
  String get all => isEnglish ? 'All' : 'الكل';
  String get today => isEnglish ? 'Today' : 'اليوم';
  String get yesterday => isEnglish ? 'Yesterday' : 'أمس';
  String inDays(int d) => isEnglish ? 'In $d days' : 'بعد $d يوم';

  // Transactions Tab
  String get accountsLog => isEnglish ? 'Account Activity' : 'سجل الحسابات';
  String get transactionsTitle => isEnglish ? 'Transactions' : 'المعاملات';
  String txCountLabel(int n) => isEnglish ? '$n items' : '$n عملية';
  String get expenses => isEnglish ? 'Expenses' : 'مصروفات';
  String get review => isEnglish ? 'Review' : 'مراجعة';
  String get searchHint => isEnglish
      ? 'Search merchant, InstaPay, bank, or amount...'
      : 'ابحث باسم التاجر، InstaPay، البنك أو المبلغ...';
  String get noMatchingTx =>
      isEnglish ? 'No matching transactions' : 'لا توجد معاملات مطابقة';
  String get resetFilters =>
      isEnglish ? 'Reset filters' : 'إعادة ضبط الفلاتر';
  String get excludedFromSpend => isEnglish ? 'Excluded' : 'خارج الصرف';
  String get needsAmount => isEnglish ? 'Needs amount' : 'تحتاج مبلغ';

  // Insights Tab
  String get smartInsights =>
      isEnglish ? 'Monthly Overview' : 'ملخصك المالي';
  String get insightsTitle => isEnglish ? 'Insights' : 'التحليلات';
  String get monthlyWrapped => isEnglish ? 'Monthly Summary' : 'ملخص الشهر';
  String get last7Days => isEnglish ? 'Last 7 Days' : 'آخر 7 أيام';
  String get currentCycle => isEnglish ? 'Current Cycle' : 'الدورة الحالية';
  String get totalLast7Days =>
      isEnglish ? 'Last 7 Days Total' : 'إجمالي آخر 7 أيام';
  String get totalCurrentCycle =>
      isEnglish ? 'Current Cycle Total' : 'إجمالي الدورة الحالية';
  String get spendingDistribution =>
      isEnglish ? 'Spending Breakdown' : 'توزيع المصروفات';
  String get showTotal => isEnglish ? 'Show total' : 'عرض الإجمالي';
  String get monthTotal => isEnglish ? 'Month Total' : 'إجمالي الشهر';
  String get topCategory => isEnglish ? 'Top Category' : 'أعلى فئة';
  String get topMerchant => isEnglish ? 'Top Merchant' : 'أكثر جهة';
  String get categoryDetails =>
      isEnglish ? 'Category Details' : 'تفاصيل الفئات';
  String get noConfirmedExpenses => isEnglish
      ? 'No confirmed expenses this month yet'
      : 'لا توجد مصروفات مؤكدة هذا الشهر بعد';

  // Settings Tab
  String get settingsTitle => isEnglish ? 'Settings' : 'الإعدادات';
  String get vaultTitle =>
      isEnglish ? 'Geeby • Personal Vault' : 'جَيْبي • خزنتك الشخصية';
  String vaultSub(int txCount, int accCount) => isEnglish
      ? '$txCount transactions • $accCount accounts • Local only'
      : '$txCount معاملة • $accCount حساب • مشفر محلياً';
  String get secAppearance =>
      isEnglish ? 'Appearance & Typography' : 'المظهر والخط';
  String get darkMode => isEnglish ? 'Dark Mode' : 'الوضع الليلي';
  String get appFont => isEnglish ? 'App Font' : 'خط التطبيق';
  String get language => isEnglish ? 'Language' : 'اللغة • Language';
  String get secFinance =>
      isEnglish ? 'Finance & Accounts' : 'المالية وحساباتي';
  String get myAccounts =>
      isEnglish ? 'My Accounts (InstaPay & Banks)' : 'حساباتي (InstaPay والبنوك)';
  String get billingAndBudget =>
      isEnglish ? 'Billing Cycle & Budget' : 'دورة الشهر والميزانية';
  String get fxRates =>
      isEnglish ? 'Currency Rates (FX)' : 'أسعار العملات الأجنبية (FX)';
  String get smartRules =>
      isEnglish ? 'Smart Categorization Rules' : 'القواعد الذكية للتصنيف';
  String get secSync => isEnglish ? 'Automatic Sync' : 'الربط التلقائي';
  String get iosShortcutsGuide =>
      isEnglish ? 'Apple Shortcuts Video Guide' : 'دليل ربط Apple Shortcuts';
  String get ready => isEnglish ? 'Ready' : 'جاهز';
  String get enabled => isEnglish ? 'Enabled' : 'مفعّل';
  String get enable => isEnglish ? 'Enable' : 'تفعيل';
  String get secSecurity => isEnglish ? 'Security & Data' : 'الأمان والبيانات';
  String get faceIdBackup =>
      isEnglish ? 'FaceID, Export & Backup' : 'FaceID والنسخ الاحتياطي';
  String get previewOnboarding =>
      isEnglish ? 'Preview Welcome Tour' : 'معاينة شاشة الترحيب';
  String get footerPrivacy => isEnglish
      ? 'Geeby v1.0 • 100% local privacy on your device'
      : 'جَيْبي v1.0 • خصوصية محلية 100% على جهازك';

  String categoryShareMeta(int count, double pct) {
    final pctStr = '${pct.toStringAsFixed(0)}%';
    if (isEnglish) {
      return '$count ${count == 1 ? 'item' : 'items'} • $pctStr';
    }
    return '$count ${count == 1 ? 'عملية' : 'عمليات'} • $pctStr';
  }

  /// Translates common Egyptian payment source names dynamically between AR & EN.
  String localizeSource(String raw) {
    final key = raw.trim();
    if (isEnglish) {
      return switch (key) {
        'كاش' => 'Cash',
        'كارت بنك' => 'Bank Card',
        'محفظة' => 'Wallet',
        'بنك مصر' => 'Banque Misr',
        'البنك الأهلي' => 'NBE',
        'بنك' => 'Bank',
        'InstaPay / تسوية' => 'InstaPay / Split',
        _ => raw,
      };
    }
    return switch (key.toLowerCase()) {
      'cash' => 'كاش',
      'bank card' => 'كارت بنك',
      'wallet' => 'محفظة',
      'banque misr' => 'بنك مصر',
      'instapay / split' => 'InstaPay / تسوية',
      _ => raw,
    };
  }

  // Clipboard Banner
  String clipboardDetected(String dirLabel) => isEnglish
      ? 'Copied transaction detected ($dirLabel)'
      : 'تم اكتشاف معاملة منسوخة ($dirLabel)';
  String get add => isEnglish ? 'Add' : 'إضافة';
}
