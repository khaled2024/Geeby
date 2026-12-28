import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';

class RawNotificationEvent {
  const RawNotificationEvent({
    required this.packageName,
    required this.title,
    required this.text,
    required this.timestamp,
  });

  final String packageName;
  final String title;
  final String text;
  final DateTime timestamp;

  factory RawNotificationEvent.fromMap(Map<dynamic, dynamic> map) {
    final tsMs = (map['timestampMs'] as num?)?.toInt() ??
        DateTime.now().millisecondsSinceEpoch;
    return RawNotificationEvent(
      packageName: map['packageName']?.toString() ?? '',
      title: map['title']?.toString() ?? '',
      text: map['text']?.toString() ?? '',
      timestamp: DateTime.fromMillisecondsSinceEpoch(tsMs),
    );
  }
}

class PlatformIngestionBridge {
  static const _methodChannel = MethodChannel('com.geeby/ingestion');
  static const _eventChannel = EventChannel('com.geeby/ingestion_stream');

  bool get isAndroid => Platform.isAndroid;
  bool get isIOS => Platform.isIOS;

  Future<bool> isNotificationAccessGranted() async {
    if (!isAndroid) return false;
    try {
      return await _methodChannel.invokeMethod<bool>(
            'isNotificationAccessGranted',
          ) ??
          false;
    } on PlatformException {
      return false;
    }
  }

  Future<void> openNotificationAccessSettings() async {
    if (!isAndroid) return;
    try {
      await _methodChannel.invokeMethod('openNotificationAccessSettings');
    } on PlatformException {
      // Ignore on unsupported devices
    }
  }

  Future<bool> isBatteryOptimizationIgnored() async {
    if (!isAndroid) return true;
    try {
      return await _methodChannel.invokeMethod<bool>(
            'isBatteryOptimizationIgnored',
          ) ??
          false;
    } on PlatformException {
      return false;
    }
  }

  Future<void> openBatteryOptimizationSettings() async {
    if (!isAndroid) return;
    try {
      await _methodChannel.invokeMethod('openBatteryOptimizationSettings');
    } on PlatformException {
      // Ignore
    }
  }

  Future<List<RawNotificationEvent>> drainPendingNotifications() async {
    if (!isAndroid && !isIOS) return const [];
    try {
      final rawList = await _methodChannel.invokeMethod<List<dynamic>>(
        'drainPendingNotifications',
      );
      if (rawList == null) return const [];
      return rawList
          .whereType<Map<dynamic, dynamic>>()
          .map(RawNotificationEvent.fromMap)
          .toList();
    } on PlatformException {
      return const [];
    }
  }

  Stream<RawNotificationEvent> watchLiveNotifications() {
    if (!isAndroid && !isIOS) return const Stream.empty();
    return _eventChannel
        .receiveBroadcastStream()
        .where((e) => e is Map)
        .map((e) => RawNotificationEvent.fromMap(e as Map<dynamic, dynamic>));
  }

  /// Consumes a pending quick-action route launched from an iOS AppIntent,
  /// Android App Shortcut, or Home Screen Widget (`quick_add` or `paste_sms`).
  Future<String?> consumePendingShortcutAction() async {
    if (!isAndroid && !isIOS) return null;
    try {
      return await _methodChannel.invokeMethod<String>(
        'consumePendingShortcutAction',
      );
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  /// Runs on-device Apple Vision OCR on an InstaPay/Bank receipt image (iOS).
  Future<String?> recognizeReceiptText(String imagePath) async {
    if (!isIOS) return null;
    try {
      return await _methodChannel.invokeMethod<String>(
        'recognizeReceiptText',
        {'path': imagePath},
      );
    } on PlatformException {
      return null;
    }
  }
}
