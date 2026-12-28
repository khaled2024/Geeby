import 'package:geeby/core/data/database/geeby_database.dart';
import 'package:geeby/core/services/parser/arabic_normalizer.dart';
import 'package:geeby/core/services/parser/egypt_transaction_parser.dart';
import 'package:geeby/core/services/parser/parsed_transaction.dart';

/// Parses casual Egyptian Arabic, English, and code-switched voice phrases
/// (e.g. "غدا 150 جنيه", "coffee 85", "تحويل انستا باي 500 للكهرباء", "شحن 50")
/// on top of the existing [EgyptTransactionParser] + user [MerchantRule]s.
class VoicePhraseParser {
  VoicePhraseParser(this._bankParser);

  final EgyptTransactionParser _bankParser;

  static final _bareNumberRegex =
      RegExp(r'(\d{1,3}(?:,\d{3})+(?:\.\d{1,2})?|\d+(?:\.\d{1,2})?)');

  static const Map<String, String> _spokenCategoryKeywords = {
    // Food & Cafes (Egyptian Arabic + English)
    'كفتيريا': 'food',
    'كافتيريا': 'food',
    'كافتريا': 'food',
    'كافيتريا': 'food',
    'كافيه': 'food',
    'كوفي': 'food',
    'قهوه': 'food',
    'شاي': 'food',
    'نسكافيه': 'food',
    'عصير': 'food',
    'قصب': 'food',
    'غدا': 'food',
    'غداء': 'food',
    'فطار': 'food',
    'عشا': 'food',
    'عشاء': 'food',
    'اكل': 'food',
    'مطعم': 'food',
    'سندوتش': 'food',
    'ساندوتش': 'food',
    'كشري': 'food',
    'فول': 'food',
    'طعميه': 'food',
    'شاورما': 'food',
    'كريب': 'food',
    'بيتزا': 'food',
    'برجر': 'food',
    'فراخ': 'food',
    'مشويات': 'food',
    'كباب': 'food',
    'كفته': 'food',
    'سمك': 'food',
    'حلواني': 'food',
    'حلويات': 'food',
    'ايس كريم': 'food',
    'مخبز': 'food',
    'فرن': 'food',
    'بوفيه': 'food',
    'تيك اواي': 'food',
    'دليفري': 'food',
    'coffee': 'food',
    'cafeteria': 'food',
    'lunch': 'food',
    'dinner': 'food',
    'breakfast': 'food',
    'cafe': 'food',
    'food': 'food',
    'burger': 'food',
    'pizza': 'food',
    'restaurant': 'food',
    'snack': 'food',
    'tea': 'food',
    // Groceries
    'سوبرماركت': 'groceries',
    'سوبر ماركت': 'groceries',
    'ماركت': 'groceries',
    'بقاله': 'groceries',
    'بقال': 'groceries',
    'كشك': 'groceries',
    'خضار': 'groceries',
    'فاكهه': 'groceries',
    'جزار': 'groceries',
    'لحمه': 'groceries',
    'لبن': 'groceries',
    'جبنه': 'groceries',
    'عيش': 'groceries',
    'مياه معدنيه': 'groceries',
    'grocery': 'groceries',
    'groceries': 'groceries',
    'market': 'groceries',
    'supermarket': 'groceries',
    // Transport
    'بنزين': 'transport',
    'تفويل': 'transport',
    'تفويله': 'transport',
    'بنزينه': 'transport',
    'مواصلات': 'transport',
    'تاكسي': 'transport',
    'مترو': 'transport',
    'قطر': 'transport',
    'قطار': 'transport',
    'ميكروباص': 'transport',
    'توك توك': 'transport',
    'توكتوك': 'transport',
    'اتوبيس': 'transport',
    'باص': 'transport',
    'اوبر': 'transport',
    'كريم': 'transport',
    'اندرايف': 'transport',
    'ديدي': 'transport',
    'ركنه': 'transport',
    'سايس': 'transport',
    'جراج': 'transport',
    'كارته': 'transport',
    'ميكانيكي': 'transport',
    'غسيل عربيه': 'transport',
    'uber': 'transport',
    'didi': 'transport',
    'fuel': 'transport',
    'gas': 'transport',
    'taxi': 'transport',
    'parking': 'transport',
    'metro': 'transport',
    // Bills & Utilities
    'كهرباء': 'bills',
    'كهربا': 'bills',
    'مياه': 'bills',
    'ميه': 'bills',
    'غاز': 'bills',
    'نت': 'bills',
    'انترنت': 'bills',
    'راوتر': 'bills',
    'باقه': 'bills',
    'شحن': 'bills',
    'رصيد': 'bills',
    'فاتوره': 'bills',
    'ايجار': 'bills',
    'صيانه': 'bills',
    'بواب': 'bills',
    'قسط': 'bills',
    'electricity': 'bills',
    'internet': 'bills',
    'recharge': 'bills',
    'bill': 'bills',
    'rent': 'bills',
    'water': 'bills',
    // Subscriptions
    'اشتراك': 'subscriptions',
    'نتفلكس': 'subscriptions',
    'سبوتيفاي': 'subscriptions',
    'شاهد': 'subscriptions',
    'واتش ات': 'subscriptions',
    'انغامي': 'subscriptions',
    'جيم': 'subscriptions',
    'نادي': 'subscriptions',
    'subscription': 'subscriptions',
    'gym': 'subscriptions',
    // Shopping
    'ملابس': 'shopping',
    'هدوم': 'shopping',
    'شوبنج': 'shopping',
    'لبس': 'shopping',
    'جزمه': 'shopping',
    'كوتشي': 'shopping',
    'تيشيرت': 'shopping',
    'بنطلون': 'shopping',
    'قميص': 'shopping',
    'شنطه': 'shopping',
    'ساعه': 'shopping',
    'عطر': 'shopping',
    'برفان': 'shopping',
    'هديه': 'shopping',
    'مكتبه': 'shopping',
    'مول': 'shopping',
    'حلاق': 'shopping',
    'كوافير': 'shopping',
    'shopping': 'shopping',
    'clothes': 'shopping',
    'shoes': 'shopping',
    'gift': 'shopping',
    // Health
    'دوا': 'health',
    'دواء': 'health',
    'علاج': 'health',
    'صيدليه': 'health',
    'دكتور': 'health',
    'طبيب': 'health',
    'عياده': 'health',
    'مستشفي': 'health',
    'كشف': 'health',
    'تحاليل': 'health',
    'اشعه': 'health',
    'اسنان': 'health',
    'pharmacy': 'health',
    'doctor': 'health',
    'medicine': 'health',
    'clinic': 'health',
    'hospital': 'health',
  };

  static const _spokenIncomeTriggers = [
    'مرتب',
    'قبض',
    'قبضت',
    'استلمت',
    'دخل',
    'تحويل ليا',
    'جالي',
    'حولي',
    'salary',
    'income',
    'received',
    'paid me',
    'bonus',
    'freelance',
  ];

  static const _spokenSelfTransferTriggers = [
    'لنفسي',
    'لحسابي',
    'بين حساباتي',
    'تحويل داخلي',
    'شحن محفظتي',
    'to myself',
    'own account',
    'self transfer',
    'internal transfer',
  ];

  static const _noiseWords = {
    'جنيه',
    'جنيهات',
    'ج.م',
    'جم',
    'مصري',
    'egp',
    'usd',
    'eur',
    'sar',
    'aed',
    'زود',
    'زودلي',
    'سجل',
    'سجلي',
    'ضيف',
    'ضيفلي',
    'اضف',
    'حط',
    'حطلي',
    'اكتب',
    'اعمل',
    'دفعت',
    'صرفت',
    'اشتريت',
    'جبت',
    'خدت',
    'عملت',
    'مصروف',
    'معامله',
    'بمبلغ',
    'بقيمه',
    'ب',
    'علي',
    'على',
    'في',
    'من',
    'الي',
    'الى',
    'عند',
    'مع',
    'عشان',
    'علشان',
    'النهارده',
    'اليوم',
    'امبارح',
    'ل',
    'تحويل',
    'انستا',
    'باي',
    'انستاباي',
    'instapay',
    'كاش',
    'cash',
    'كارت',
    'card',
    'add',
    'log',
    'record',
    'paid',
    'spent',
    'bought',
    'for',
    'at',
    'in',
    'on',
    'to',
    'the',
    'a',
    'transferred',
    'transfer',
  };

  ParsedTransaction parsePhrase({
    required String transcript,
    List<UserAccount> userAccounts = const [],
    List<MerchantRule> learnedRules = const [],
    DateTime? timestamp,
  }) {
    final now = timestamp ?? DateTime.now();
    final raw = transcript.trim();
    final norm = ArabicNormalizer.normalize(raw);
    final lower = norm.toLowerCase();

    // 1. Run existing bank/InstaPay parser first (handles formal/semi-formal phrases cleanly)
    final ownIds = userAccounts.map((a) => a.identifier).toList();
    final customCats = <String, String>{
      for (final r in learnedRules)
        if (!r.isSelfTransfer) r.keyword.toLowerCase(): r.categoryId,
    };
    final customSelf = learnedRules
        .where((r) => r.isSelfTransfer)
        .map((r) => r.keyword)
        .toList();

    final bankParsed = _bankParser.parse(
      rawText: raw,
      timestamp: now,
      userOwnIdentifiers: ownIds,
      customMerchantCategories: customCats,
      customSelfTransferMerchants: customSelf,
    );

    // 2. Amount: use bank parser's amount or fall back to bare spoken number
    var amount = bankParsed.amount;
    var currency = bankParsed.currency;
    if (amount <= 0) {
      final numMatch = _bareNumberRegex.firstMatch(norm);
      if (numMatch != null) {
        amount = double.tryParse(numMatch.group(1)!.replaceAll(',', '')) ?? 0.0;
      }
      if (lower.contains('دولار') || lower.contains('usd') || lower.contains('\$')) {
        currency = 'USD';
      } else if (lower.contains('يورو') || lower.contains('eur')) {
        currency = 'EUR';
      } else if (lower.contains('ريال') || lower.contains('sar')) {
        currency = 'SAR';
      } else {
        currency = 'EGP';
      }
    }

    // 3. Payment source detection
    var sourceName = bankParsed.sourceName;
    if (lower.contains('انستا') || lower.contains('instapay')) {
      sourceName = 'InstaPay';
    } else if (lower.contains('كارت') || lower.contains('card') || lower.contains('فيزا')) {
      sourceName = 'كارت بنك';
    } else if (lower.contains('محفظه') || lower.contains('فودافون') || lower.contains('wallet')) {
      sourceName = 'محفظة';
    } else if (sourceName == 'إدخال يدوي' ||
        sourceName == 'غير محدد' ||
        sourceName.isEmpty) {
      sourceName = 'كاش';
    }

    // 4. Direction (expense / income / selfTransfer)
    var direction = bankParsed.direction;
    if (_spokenSelfTransferTriggers.any((k) => lower.contains(k))) {
      direction = TransactionDirection.selfTransfer;
    } else if (_spokenIncomeTriggers.any((k) => lower.contains(k))) {
      direction = TransactionDirection.income;
    }

    // 5. Category (learned rules -> bank parser -> spoken colloquial keywords)
    var categoryId = bankParsed.suggestedCategoryId;
    if (direction == TransactionDirection.income) {
      categoryId = 'income';
    } else if (direction == TransactionDirection.selfTransfer) {
      categoryId = 'self_transfer';
    } else {
      for (final rule in learnedRules) {
        final rk = ArabicNormalizer.normalize(rule.keyword).toLowerCase();
        if (rk.isNotEmpty && lower.contains(rk)) {
          categoryId = rule.isSelfTransfer ? 'self_transfer' : rule.categoryId;
          if (rule.isSelfTransfer) {
            direction = TransactionDirection.selfTransfer;
          }
          break;
        }
      }
      if (categoryId == null || categoryId == 'other') {
        for (final entry in _spokenCategoryKeywords.entries) {
          if (lower.contains(entry.key)) {
            categoryId = entry.value;
            break;
          }
        }
      }
    }
    categoryId ??= 'other';

    // 6. Merchant / concise description extracted by stripping numbers & filler words
    var merchant = bankParsed.merchantOrRecipient;
    if (merchant == null || merchant.trim().isEmpty) {
      final cleaned = norm
          .replaceAll(_bareNumberRegex, ' ')
          .replaceAll(RegExp(r'[^\w\s\u0600-\u06FF@]'), ' ')
          .split(RegExp(r'\s+'))
          .where((w) {
            if (w.isEmpty) return false;
            final lw = ArabicNormalizer.normalize(w).toLowerCase();
            return !_noiseWords.contains(lw);
          })
          .map((w) => w.startsWith('لل') && w.length > 3 ? w.substring(2) : w)
          .join(' ')
          .trim();
      if (cleaned.isNotEmpty) {
        merchant = cleaned.length > 32 ? cleaned.substring(0, 32) : cleaned;
      }
    }

    final confidence = amount > 0
        ? (categoryId != 'other' || merchant != null ? 0.90 : 0.72)
        : 0.25;

    return ParsedTransaction(
      amount: amount,
      currency: currency,
      direction: direction,
      sourceName: sourceName,
      merchantOrRecipient: merchant,
      suggestedCategoryId: categoryId,
      rawText: raw,
      timestamp: now,
      confidence: confidence,
      isSelfTransferAutoDetected:
          direction == TransactionDirection.selfTransfer,
    );
  }
}
