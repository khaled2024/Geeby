import 'dart:io';

import 'package:flutter/services.dart';

/// Pushes Geeby's live daily allowance & cycle balance to native Home Screen
/// widgets (Android AppWidgetProvider & iOS WidgetKit App Group UserDefaults).
/// Strictly respects the user's privacy blur (`eye` toggle).
class GeebyWidgetSyncService {
  static const _channel = MethodChannel('com.geeby/ingestion');

  static Future<void> sync({
    required double safeToSpendToday,
    required double remainingBudget,
    required double monthlyExpenses,
    required int daysRemaining,
    required bool privacyHidden,
    required String localeCode,
  }) async {
    if (!Platform.isAndroid && !Platform.isIOS) return;
    try {
      await _channel.invokeMethod<void>('updateHomeWidget', {
        'safeToSpendToday': safeToSpendToday,
        'remainingBudget': remainingBudget,
        'monthlyExpenses': monthlyExpenses,
        'daysRemaining': daysRemaining,
        'privacyHidden': privacyHidden,
        'localeCode': localeCode,
        'updatedAtMs': DateTime.now().millisecondsSinceEpoch,
      });
    } on PlatformException {
      // Safe no-op on unsupported platforms or tests
    } on MissingPluginException {
      // Safe no-op in widget/unit tests
    }
  }
}
