import 'dart:convert';

import 'package:geeby/core/services/parser/arabic_normalizer.dart';
import 'package:geeby/core/services/parser/parsed_transaction.dart';

/// Pure-Dart parser engine for Egyptian banks, wallets, and InstaPay messages.
class EgyptTransactionParser {
  EgyptTransactionParser({
    Map<String, String>? packageSources,
    Map<String, String>? merchantCategories,
  })  : _packageSources = packageSources ?? defaultPackageSources,
        _merchantCategories = merchantCategories ?? defaultMerchantCategories;

  factory EgyptTransactionParser.fromRulesJson(String jsonString) {
    final decoded = jsonDecode(jsonString) as Map<String, dynamic>;
    final sources = (decoded['sources'] as Map<String, dynamic>?)
            ?.map((k, v) => MapEntry(k, v.toString())) ??
        defaultPackageSources;
    final categories = (decoded['merchantCategories'] as Map<String, dynamic>?)
            ?.map((k, v) => MapEntry(k.toLowerCase(), v.toString())) ??
        defaultMerchantCategories;
    return EgyptTransactionParser(
      packageSources: sources,
      merchantCategories: categories,
    );
  }

  final Map<String, String> _packageSources;
  final Map<String, String> _merchantCategories;

  static const Map<String, String> defaultPackageSources = {
    'com.egyptianbanks.instapay': 'InstaPay',
    'com.nbe.alahlymobile': 'البنك الأهلي',
    'com.cib.cibmobile': 'CIB',
    'com.banquemisr.bmOnline': 'بنك مصر',
    'com.qnb.egypt': 'QNB',
    'com.alexbank.mobile': 'بنك الإسكندرية',
    'com.vodafone.anavodafone': 'فودافون كاش',
    'com.telda.app': 'Telda',
    'com.fawry.myfawry': 'فوري',
  };

  static const Map<String, String> defaultMerchantCategories = {
    'talabat': 'food',
    'طلبات': 'food',
    'breadfast': 'food',
    'starbucks': 'food',
    'cilantro': 'food',
    'mcdonalds': 'food',
    'kfc': 'food',
    'uber': 'transport',
    'اوبر': 'transport',
    'indrive': 'transport',
    'careem': 'transport',
    'كريم': 'transport',
    'chillout': 'transport',
    'mobil': 'transport',
    'carrefour': 'groceries',
    'كارفور': 'groceries',
    'seoudi': 'groceries',
    'سعودي': 'groceries',
    'kazyon': 'groceries',
    'fawry': 'bills',
    'فوري': 'bills',
    'vodafone': 'bills',
    'orange': 'bills',
    'etisalat': 'bills',
    'netflix': 'subscriptions',
    'spotify': 'subscriptions',
    'shahid': 'subscriptions',
    'amazon': 'shopping',
    'noon': 'shopping',
    'el ezaby': 'health',
    'العزبي': 'health',
    'pharmacy': 'health',
    'صيدلية': 'health',
  };

  // Amount + currency patterns (handles "EGP 1,250.50", "1250 ج.م", "500.00 جنيه", "USD 15.99")
  static final _currencyBeforeAmount = RegExp(
    r'(EGP|USD|EUR|SAR|AED|ج\.م|جم|جنيه(?:\s+مصري)?)\s*[:\-]?\s*(\d{1,3}(?:,\d{3})*(?:\.\d{1,2})?|\d+(?:\.\d{1,2})?)',
    caseSensitive: false,
  );

  static final _amountBeforeCurrency = RegExp(
    r'(\d{1,3}(?:,\d{3})*(?:\.\d{1,2})?|\d+(?:\.\d{1,2})?)\s*(EGP|USD|EUR|SAR|AED|ج\.م|جم|جنيه(?:\s+مصري)?)',
    caseSensitive: false,
  );

  // Fallback amount near Arabic/English financial keywords
  static final _keywordAmount = RegExp(
    r'(?:مبلغ|بقيمة|قيمته|amount|of)\s*[:\-]?\s*(\d{1,3}(?:,\d{3})*(?:\.\d{1,2})?|\d+(?:\.\d{1,2})?)',
    caseSensitive: false,
  );

  // Card / account last 4 digits
  static final _last4Regex = RegExp(
    r'(?:ending(?:\s+with|\s+in)?|card|account|بطاقة|بطاقه|حساب|كارت|xx+|[*]{2,4})\s*[:#\-]?\s*(\d{4})\b',
    caseSensitive: false,
  );

  // Counterparty / merchant extraction patterns
  static final _merchantPatterns = [
    // InstaPay IPA address e.g. khaled@instapay
    RegExp(r'([a-zA-Z0-9._\-]+@instapay)', caseSensitive: false),
    // English "at <Merchant>" or "to <Recipient>" or "from <Sender>"
    RegExp(
      r'(?:\bat\b|\bto\b|\bfrom\b|\bmerchant\b)\s+([A-Za-z0-9\u0600-\u06FF\s&._\-]{2,36}?)(?=\s*(?:on\b|at\b|for\b|with\b|ref|balance|avail|في\b|بتاريخ|الرصيد|برقم|[.,\n]|$))',
      caseSensitive: false,
    ),
    // Arabic "لدى <التاجر>" or "إلى <المستلم>" or "من <المرسل>"
    RegExp(
      r'(?:لدي|لدى|إلي|إلى|الي|الى|لحساب)\s+([A-Za-z0-9\u0600-\u06FF\s&._\-@]{2,36}?)(?=\s*(?:بتاريخ|في\b|بمبلغ|بقيمه|بقيمة|الرصيد|برقم|[.,\n]|$))',
      caseSensitive: false,
    ),
  ];

  static const _incomeKeywords = [
    'تم ايداع',
    'ايداع',
    'تم استلام',
    'استلام مبلغ',
    'استلمت',
    'اضافه مبلغ',
    'استرداد',
    'مرتب',
    'راتب',
    'credited',
    'received',
    'deposited',
    'refund',
    'cashback',
    'salary',
    'incoming transfer',
  ];

  static const _expenseKeywords = [
    'تم خصم',
    'خصم مبلغ',
    'خصم',
    'تم تحويل',
    'تحويل مبلغ',
    'حولت',
    'دفع',
    'سداد',
    'سحب',
    'شراء',
    'معامله شراء',
    'debited',
    'deducted',
    'paid',
    'payment',
    'purchase',
    'withdrawn',
    'withdrawal',
    'sent',
    'transferred to',
    'outgoing transfer',
    'pos',
  ];

  static const _selfTransferKeywords = [
    'تحويل داخلي',
    'شحن محفظه',
    'شحن المحفظه',
    'wallet top-up',
    'wallet topup',
    'top up wallet',
    'between your accounts',
    'بين حساباتك',
  ];

  ParsedTransaction parse({
    required String rawText,
    required DateTime timestamp,
    String? title,
    String? packageName,
    List<String> userOwnIdentifiers = const [],
    Map<String, String> customMerchantCategories = const {},
    List<String> customSelfTransferMerchants = const [],
  }) {
    final combinedRaw =
        (title != null && title.trim().isNotEmpty) ? '$title - $rawText' : rawText;
    final normalized = ArabicNormalizer.normalize(combinedRaw);
    final matchable = ArabicNormalizer.normalizeForMatching(combinedRaw);

    final sourceName = _detectSource(packageName, matchable);
    final amountResult = _extractAmountAndCurrency(normalized);
    final last4 = _extractLast4(normalized);
    final merchant = _extractMerchant(normalized);

    var direction = _detectDirection(matchable);
    var isSelfTransferAuto = false;

    // Auto-detect self-transfer from keywords or user's own accounts/IPAs
    if (_isSelfTransfer(
      matchable: matchable,
      merchant: merchant,
      userOwnIdentifiers: userOwnIdentifiers,
      customSelfTransferMerchants: customSelfTransferMerchants,
    )) {
      direction = const _DirectionResult(
        direction: TransactionDirection.selfTransfer,
        hasSignal: true,
      );
      isSelfTransferAuto = true;
    }

    final confidence = _calculateConfidence(
      amount: amountResult.amount,
      hasExplicitCurrency: amountResult.hasExplicitCurrency,
      hasDirectionSignal: direction.hasSignal,
      sourceKnown: sourceName != 'غير محدد',
      hasMerchant: merchant != null && merchant.isNotEmpty,
    );

    final suggestedCategory = direction.direction == TransactionDirection.selfTransfer
        ? 'self_transfer'
        : direction.direction == TransactionDirection.income
            ? 'income'
            : _suggestCategory(
                matchable: matchable,
                merchant: merchant,
                customRules: customMerchantCategories,
              );

    return ParsedTransaction(
      amount: amountResult.amount,
      currency: amountResult.currency,
      direction: direction.direction,
      sourceName: sourceName,
      packageName: packageName,
      merchantOrRecipient: merchant,
      accountLast4: last4,
      rawText: rawText,
      timestamp: timestamp,
      confidence: confidence,
      suggestedCategoryId: suggestedCategory,
      isSelfTransferAutoDetected: isSelfTransferAuto,
    );
  }

  String _detectSource(String? packageName, String matchable) {
    if (packageName != null && _packageSources.containsKey(packageName)) {
      return _packageSources[packageName]!;
    }
    if (matchable.contains('instapay') || matchable.contains('انستاباي')) {
      return 'InstaPay';
    }
    if (matchable.contains('cib')) return 'CIB';
    if (matchable.contains('nbe') || matchable.contains('الاهلي')) {
      return 'البنك الأهلي';
    }
    if (matchable.contains('banque misr') || matchable.contains('بنك مصر')) {
      return 'بنك مصر';
    }
    if (matchable.contains('qnb')) return 'QNB';
    if (matchable.contains('vodafone cash') || matchable.contains('فودافون كاش')) {
      return 'فودافون كاش';
    }
    if (matchable.contains('telda') || matchable.contains('تيلدا')) {
      return 'Telda';
    }
    if (matchable.contains('fawry') || matchable.contains('فوري')) {
      return 'فوري';
    }
    return 'غير محدد';
  }

  _AmountResult _extractAmountAndCurrency(String normalized) {
    // Prefer explicit currency + amount matches
    final m1 = _currencyBeforeAmount.firstMatch(normalized);
    if (m1 != null) {
      final currency = _normalizeCurrency(m1.group(1)!);
      final amount = double.tryParse(m1.group(2)!.replaceAll(',', '')) ?? 0.0;
      if (amount > 0) {
        return _AmountResult(amount: amount, currency: currency, hasExplicitCurrency: true);
      }
    }

    final m2 = _amountBeforeCurrency.firstMatch(normalized);
    if (m2 != null) {
      final amount = double.tryParse(m2.group(1)!.replaceAll(',', '')) ?? 0.0;
      final currency = _normalizeCurrency(m2.group(2)!);
      if (amount > 0) {
        return _AmountResult(amount: amount, currency: currency, hasExplicitCurrency: true);
      }
    }

    // Fallback: amount after keyword
    final m3 = _keywordAmount.firstMatch(normalized);
    if (m3 != null) {
      final amount = double.tryParse(m3.group(1)!.replaceAll(',', '')) ?? 0.0;
      if (amount > 0) {
        return _AmountResult(amount: amount, currency: 'EGP', hasExplicitCurrency: false);
      }
    }

    return const _AmountResult(amount: 0.0, currency: 'EGP', hasExplicitCurrency: false);
  }

  String _normalizeCurrency(String raw) {
    final lower = raw.toLowerCase().trim();
    if (lower.contains('ج') || lower == 'egp') return 'EGP';
    if (lower == 'usd') return 'USD';
    if (lower == 'eur') return 'EUR';
    if (lower == 'sar') return 'SAR';
    if (lower == 'aed') return 'AED';
    return 'EGP';
  }

  _DirectionResult _detectDirection(String matchable) {
    for (final kw in _incomeKeywords) {
      if (matchable.contains(kw)) {
        return const _DirectionResult(
          direction: TransactionDirection.income,
          hasSignal: true,
        );
      }
    }
    for (final kw in _expenseKeywords) {
      if (matchable.contains(kw)) {
        return const _DirectionResult(
          direction: TransactionDirection.expense,
          hasSignal: true,
        );
      }
    }
    return const _DirectionResult(
      direction: TransactionDirection.expense,
      hasSignal: false,
    );
  }

  bool _isSelfTransfer({
    required String matchable,
    required String? merchant,
    required List<String> userOwnIdentifiers,
    required List<String> customSelfTransferMerchants,
  }) {
    for (final kw in _selfTransferKeywords) {
      if (matchable.contains(kw)) return true;
    }

    final normalizedMerchant =
        merchant != null ? ArabicNormalizer.normalizeForMatching(merchant) : '';

    for (final id in userOwnIdentifiers) {
      final cleanId = ArabicNormalizer.normalizeForMatching(id);
      if (cleanId.length < 4) continue;
      // If user's own IPA or identifier appears as the recipient/merchant
      if (normalizedMerchant.contains(cleanId)) return true;
      // For IPA addresses, matching anywhere after "to/إلى"
      if (cleanId.contains('@') && matchable.contains(cleanId)) return true;
    }

    for (final custom in customSelfTransferMerchants) {
      final cleanCustom = ArabicNormalizer.normalizeForMatching(custom);
      if (cleanCustom.isNotEmpty && normalizedMerchant.contains(cleanCustom)) {
        return true;
      }
    }

    return false;
  }

  String? _extractLast4(String normalized) {
    final m = _last4Regex.firstMatch(normalized);
    return m?.group(1);
  }

  String? _extractMerchant(String normalized) {
    for (final pattern in _merchantPatterns) {
      final m = pattern.firstMatch(normalized);
      if (m != null) {
        final value = m.group(1)?.trim();
        if (value != null && value.length >= 2) {
          // Avoid capturing pure numbers as merchant names
          if (RegExp(r'^\d+([.,]\d+)?$').hasMatch(value)) continue;
          return value;
        }
      }
    }
    return null;
  }

  String _suggestCategory({
    required String matchable,
    required String? merchant,
    required Map<String, String> customRules,
  }) {
    final normalizedMerchant =
        merchant != null ? ArabicNormalizer.normalizeForMatching(merchant) : '';

    // 1. User's learned rules take top priority
    for (final entry in customRules.entries) {
      final key = ArabicNormalizer.normalizeForMatching(entry.key);
      if (key.isNotEmpty &&
          (normalizedMerchant.contains(key) || matchable.contains(key))) {
        return entry.value;
      }
    }

    // 2. Built-in Egyptian merchant dictionary
    for (final entry in _merchantCategories.entries) {
      final key = ArabicNormalizer.normalizeForMatching(entry.key);
      if (normalizedMerchant.contains(key) || matchable.contains(key)) {
        return entry.value;
      }
    }

    return 'other';
  }

  double _calculateConfidence({
    required double amount,
    required bool hasExplicitCurrency,
    required bool hasDirectionSignal,
    required bool sourceKnown,
    required bool hasMerchant,
  }) {
    if (amount <= 0) return 0.25; // Vague notification without amount -> Needs Review
    var score = 0.45;
    if (hasExplicitCurrency) score += 0.20;
    if (hasDirectionSignal) score += 0.20;
    if (sourceKnown) score += 0.10;
    if (hasMerchant) score += 0.05;
    return score.clamp(0.0, 1.0);
  }
}

class _AmountResult {
  const _AmountResult({
    required this.amount,
    required this.currency,
    required this.hasExplicitCurrency,
  });

  final double amount;
  final String currency;
  final bool hasExplicitCurrency;
}

class _DirectionResult {
  const _DirectionResult({
    required this.direction,
    required this.hasSignal,
  });

  final TransactionDirection direction;
  final bool hasSignal;
}
