/// Normalizes Arabic/Egyptian bank & InstaPay notification/SMS text
/// for reliable regex extraction and keyword matching.
class ArabicNormalizer {
  ArabicNormalizer._();

  static const _arabicIndicDigits = {
    '٠': '0',
    '١': '1',
    '٢': '2',
    '٣': '3',
    '٤': '4',
    '٥': '5',
    '٦': '6',
    '٧': '7',
    '٨': '8',
    '٩': '9',
    '۰': '0',
    '۱': '1',
    '۲': '2',
    '۳': '3',
    '۴': '4',
    '۵': '5',
    '۶': '6',
    '۷': '7',
    '۸': '8',
    '۹': '9',
    '٫': '.',
    '٬': ',',
  };

  static final _tashkeelRegex = RegExp(r'[\u064B-\u065F\u0670\u0640]');
  static final _multiSpaceRegex = RegExp(r'\s+');

  /// Converts Arabic-Indic digits to Western digits and cleans spacing/diacritics.
  static String normalize(String input) {
    final buffer = StringBuffer();
    for (var i = 0; i < input.length; i++) {
      final ch = input[i];
      buffer.write(_arabicIndicDigits[ch] ?? ch);
    }
    var result = buffer.toString();
    result = result.replaceAll(_tashkeelRegex, '');
    result = result.replaceAll(_multiSpaceRegex, ' ').trim();
    return result;
  }

  /// Stronger normalization for case-insensitive Arabic & English keyword search.
  static String normalizeForMatching(String input) {
    var result = normalize(input).toLowerCase();
    result = result
        .replaceAll('أ', 'ا')
        .replaceAll('إ', 'ا')
        .replaceAll('آ', 'ا')
        .replaceAll('ى', 'ي')
        .replaceAll('ة', 'ه');
    return result;
  }
}
