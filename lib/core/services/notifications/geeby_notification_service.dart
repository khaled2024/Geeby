import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

/// Local-only notification scheduler for Geeby installment reminders & budget alerts.
class GeebyNotificationService {
  GeebyNotificationService();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized) return;
    try {
      tz.initializeTimeZones();
      const androidSettings =
          AndroidInitializationSettings('@mipmap/ic_launcher');
      const iosSettings = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );
      const settings = InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
      );
      await _plugin.initialize(settings);
      await _plugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();
      _initialized = true;
    } catch (_) {
      // Safe fallback in headless tests or unsupported platforms
    }
  }

  Future<void> showBudgetAlert({
    required int id,
    required String categoryName,
    required double percentage,
    required double spent,
    required double limit,
    bool isEnglish = false,
  }) async {
    if (!_initialized) await initialize();
    if (!_initialized) return;
    try {
      final isOver = percentage >= 100;
      final title = isEnglish
          ? (isOver
              ? 'Exceeded $categoryName budget!'
              : '$categoryName reached ${percentage.toStringAsFixed(0)}%')
          : (isOver
              ? 'تجاوزت ميزانية $categoryName'
              : 'قربت من سقف $categoryName (${percentage.toStringAsFixed(0)}%)');
      final body = isEnglish
          ? 'You spent EGP ${spent.toStringAsFixed(0)} of EGP ${limit.toStringAsFixed(0)} this month.'
          : 'صرفت ${spent.toStringAsFixed(0)} ج.م من أصل ${limit.toStringAsFixed(0)} ج.م هذا الشهر.';

      await _plugin.show(
        3000 + id,
        title,
        body,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'geeby_budgets',
            'تنبيهات الميزانية',
            importance: Importance.high,
            priority: Priority.high,
          ),
          iOS: DarwinNotificationDetails(
            presentAlert: true,
            presentBanner: true,
            presentSound: true,
          ),
        ),
      );
    } catch (_) {}
  }

  Future<void> showMonthlyBudgetAlert({
    required double percentage,
    required double spent,
    required double limit,
    bool isEnglish = false,
  }) async {
    if (!_initialized) await initialize();
    if (!_initialized) return;
    try {
      final isOver = percentage >= 100;
      final title = isEnglish
          ? (isOver
              ? 'Monthly budget exceeded!'
              : 'Reached ${percentage.toStringAsFixed(0)}% of monthly budget')
          : (isOver
              ? 'تجاوزت الميزانية الشهرية الكلية!'
              : 'وصلت ${percentage.toStringAsFixed(0)}% من ميزانية الشهر');
      final body = isEnglish
          ? 'Total spending is EGP ${spent.toStringAsFixed(0)} of EGP ${limit.toStringAsFixed(0)}.'
          : 'إجمالي مصروفاتك وصل ${spent.toStringAsFixed(0)} ج.م من أصل ${limit.toStringAsFixed(0)} ج.م.';

      await _plugin.show(
        isOver ? 3902 : 3901,
        title,
        body,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'geeby_budgets',
            'تنبيهات الميزانية',
            importance: Importance.high,
            priority: Priority.high,
          ),
          iOS: DarwinNotificationDetails(
            presentAlert: true,
            presentBanner: true,
            presentSound: true,
          ),
        ),
      );
    } catch (_) {}
  }

  /// Schedules a monthly local reminder 2 days before the installment due day at 10:00 AM.
  Future<void> scheduleCommitmentReminder({
    required int id,
    required String title,
    required String provider,
    required double amount,
    required int dueDay,
  }) async {
    if (!_initialized) return;
    try {
      final reminderDay = (dueDay - 2) <= 0 ? 1 : (dueDay - 2);
      final now = tz.TZDateTime.now(tz.local);
      var scheduled = tz.TZDateTime(
        tz.local,
        now.year,
        now.month,
        reminderDay,
        10,
        0,
      );
      if (scheduled.isBefore(now)) {
        scheduled = tz.TZDateTime(
          tz.local,
          now.year,
          now.month + 1,
          reminderDay,
          10,
          0,
        );
      }

      await _plugin.zonedSchedule(
        2000 + id,
        'تذكير قسط قادم: $title',
        'قسط $provider بقيمة ${amount.toStringAsFixed(0)} ج.م يستحق يوم $dueDay.',
        scheduled,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'geeby_commitments',
            'تذكيرات الأقساط والاشتراكات',
            importance: Importance.high,
            priority: Priority.high,
          ),
          iOS: DarwinNotificationDetails(),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.dayOfMonthAndTime,
      );
    } catch (_) {}
  }

  Future<void> cancelCommitmentReminder(int id) async {
    if (!_initialized) return;
    try {
      await _plugin.cancel(2000 + id);
    } catch (_) {}
  }

  Future<void> showTestNotification({bool isEnglish = false}) async {
    if (!_initialized) await initialize();
    try {
      await _plugin.show(
        9999,
        isEnglish
            ? 'Geeby Alerts Active'
            : 'تنبيهات جَيْبي شغالة بنجاح',
        isEnglish
            ? 'We will alert you before upcoming bills and when any budget hits 80%.'
            : 'هننبهك تلقائياً قبل مواعيد الأقساط وعند وصول ميزانية أي فئة لـ 80%.',
        NotificationDetails(
          android: AndroidNotificationDetails(
            'geeby_general',
            isEnglish ? 'Geeby Alerts' : 'تنبيهات جَيْبي',
            importance: Importance.high,
            priority: Priority.high,
          ),
          iOS: const DarwinNotificationDetails(
            presentAlert: true,
            presentBanner: true,
            presentSound: true,
          ),
        ),
      );
    } catch (_) {}
  }
}
