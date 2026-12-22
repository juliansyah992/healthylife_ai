import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import '../models/health_models.dart';
import 'web_notification_stub.dart'
    if (dart.library.html) 'web_notification_web.dart';

class NotificationService {
  NotificationService._();

  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static bool _isInitialized = false;

  static final StreamController<({String title, String body})>
      _inAppController =
      StreamController<({String title, String body})>.broadcast();

  static Stream<({String title, String body})> get inAppNotifications =>
      _inAppController.stream;

  static final Map<int, Timer> _webTimers = {};

  // Fixed ID ranges for recurring daily reminders
  static const List<int> _waterReminderIds = [
    1101,
    1102,
    1103,
    1104,
    1105,
    1106,
    1107,
  ];
  static const List<int> _waterReminderHours = [8, 10, 12, 14, 16, 18, 20];

  static const int _exerciseReminderId = 1201;
  static const int _bedtimeReminderId = 1301;
  static const int _wakeAlarmId = 1302;
  static const List<int> _mealReminderIds = [1401, 1402, 1403];

  static Future<void> initialize() async {
    if (_isInitialized) return;
    if (kIsWeb) {
      _isInitialized = true;
      return;
    }

    tz_data.initializeTimeZones();
    _configureLocalTimezone();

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
    _isInitialized = true;
  }

  static void _configureLocalTimezone() {
    try {
      final offsetMs = DateTime.now().timeZoneOffset.inMilliseconds;
      const preferredZones = [
        'Asia/Jakarta',
        'Asia/Makassar',
        'Asia/Jayapura',
        'Asia/Singapore',
      ];
      for (final name in preferredZones) {
        final loc = tz.timeZoneDatabase.locations[name];
        if (loc != null && loc.currentTimeZone.offset == offsetMs) {
          tz.setLocalLocation(loc);
          return;
        }
      }
      for (final loc in tz.timeZoneDatabase.locations.values) {
        if (loc.currentTimeZone.offset == offsetMs) {
          tz.setLocalLocation(loc);
          return;
        }
      }
    } catch (e) {
      debugPrint('[Notif] Gagal mengatur timezone lokal: $e');
    }
  }

  static Future<bool> requestPermissions() async {
    await initialize();
    if (kIsWeb) {
      return requestWebNotificationPermission();
    }

    try {
      final androidImpl = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      if (androidImpl != null) {
        final granted = await androidImpl.requestNotificationsPermission();
        await androidImpl.requestExactAlarmsPermission();
        return granted ?? true;
      }

      final iosImpl = _plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();
      if (iosImpl != null) {
        final granted = await iosImpl.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        );
        return granted ?? true;
      }
    } catch (e) {
      debugPrint('[Notif] Request permission error: $e');
    }
    return true;
  }

  static NotificationDetails _details({
    required String channelId,
    required String channelName,
    required String channelDescription,
    bool isAlarm = false,
  }) {
    final androidDetails = AndroidNotificationDetails(
      channelId,
      channelName,
      channelDescription: channelDescription,
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
      category: isAlarm
          ? AndroidNotificationCategory.alarm
          : AndroidNotificationCategory.reminder,
    );
    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );
    return NotificationDetails(android: androidDetails, iOS: iosDetails);
  }

  static Future<void> showNotification({
    required String title,
    required String body,
    int id = 0,
  }) async {
    await initialize();
    if (kIsWeb) {
      _inAppController.add((title: title, body: body));
      await showWebNotification(title: title, body: body);
      return;
    }

    await _plugin.show(
      id,
      title,
      body,
      _details(
        channelId: 'vyra_notifications',
        channelName: 'VYRA Health Notifications',
        channelDescription: 'Pengingat & info kesehatan harian',
      ),
    );
  }

  static void _scheduleWebTimer({
    required int id,
    required DateTime scheduledTime,
    required String title,
    required String body,
    required bool repeatDaily,
  }) {
    _webTimers[id]?.cancel();
    final delay = scheduledTime.difference(DateTime.now());
    if (delay.isNegative) return;

    _webTimers[id] = Timer(delay, () {
      showNotification(id: id, title: title, body: body);
      if (repeatDaily) {
        _scheduleWebTimer(
          id: id,
          scheduledTime: scheduledTime.add(const Duration(days: 1)),
          title: title,
          body: body,
          repeatDaily: true,
        );
      }
    });
  }

  static Future<void> _cancelById(int id) async {
    _webTimers.remove(id)?.cancel();
    if (!kIsWeb) {
      await _plugin.cancel(id);
    }
  }

  static Future<void> _cancelAll() async {
    for (final timer in _webTimers.values) {
      timer.cancel();
    }
    _webTimers.clear();
    if (!kIsWeb) {
      await _plugin.cancelAll();
    }
  }

  static Future<void> _scheduleDaily({
    required int id,
    required int hour,
    required int minute,
    required String title,
    required String body,
    required String channelId,
    required String channelName,
    required String channelDescription,
    bool isAlarm = false,
  }) async {
    await initialize();

    if (kIsWeb) {
      final now = DateTime.now();
      var scheduled = DateTime(now.year, now.month, now.day, hour, minute);
      if (scheduled.isBefore(now)) {
        scheduled = scheduled.add(const Duration(days: 1));
      }
      _scheduleWebTimer(
        id: id,
        scheduledTime: scheduled,
        title: title,
        body: body,
        repeatDaily: true,
      );
      return;
    }

    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );
    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }

    final details = _details(
      channelId: channelId,
      channelName: channelName,
      channelDescription: channelDescription,
      isAlarm: isAlarm,
    );

    await _zonedScheduleSafe(
      id: id,
      title: title,
      body: body,
      scheduledTime: scheduled,
      details: details,
      matchComponents: DateTimeComponents.time,
    );
  }

  static Future<void> _zonedScheduleSafe({
    required int id,
    required String title,
    required String body,
    required tz.TZDateTime scheduledTime,
    required NotificationDetails details,
    DateTimeComponents? matchComponents,
  }) async {
    try {
      await _plugin.zonedSchedule(
        id,
        title,
        body,
        scheduledTime,
        details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: matchComponents,
      );
    } catch (e) {
      debugPrint('[Notif] Exact alarm fallback to inexact: $e');
      try {
        await _plugin.zonedSchedule(
          id,
          title,
          body,
          scheduledTime,
          details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
          matchDateTimeComponents: matchComponents,
        );
      } catch (err) {
        debugPrint('[Notif] Schedule notification error: $err');
      }
    }
  }

  static Future<void> scheduleWaterReminders({int dailyTarget = 8}) async {
    await cancelWaterReminders();
    for (var i = 0; i < _waterReminderHours.length; i++) {
      final hour = _waterReminderHours[i];
      await _scheduleDaily(
        id: _waterReminderIds[i],
        hour: hour,
        minute: 0,
        title: 'Alarm Minum Air',
        body:
            'Waktunya minum 1 gelas air putih! Target harianmu $dailyTarget gelas.',
        channelId: 'vyra_water_alarm',
        channelName: 'Alarm Pengingat Minum',
        channelDescription: 'Pengingat minum air setiap 2 jam (08.00–20.00)',
        isAlarm: true,
      );
    }
  }

  static Future<void> cancelWaterReminders() async {
    for (final id in _waterReminderIds) {
      await _cancelById(id);
    }
  }

  static Future<void> scheduleExerciseReminder({
    int hour = 17,
    int minute = 0,
    int targetMinutes = 30,
  }) async {
    await _scheduleDaily(
      id: _exerciseReminderId,
      hour: hour,
      minute: minute,
      title: 'Waktunya Olahraga!',
      body: 'Yuk bergerak $targetMinutes menit hari ini untuk jaga kebugaranmu.',
      channelId: 'vyra_exercise_alarm',
      channelName: 'Pengingat Olahraga',
      channelDescription: 'Pengingat jadwal olahraga harian',
      isAlarm: true,
    );
  }

  static Future<void> cancelExerciseReminder() async {
    await _cancelById(_exerciseReminderId);
  }

  static Future<void> scheduleSleepReminders({
    required int bedtimeHour,
    required int bedtimeMinute,
    required int wakeHour,
    required int wakeMinute,
  }) async {
    final now = DateTime.now();
    final bedDt = DateTime(now.year, now.month, now.day, bedtimeHour, bedtimeMinute)
        .subtract(const Duration(minutes: 15));

    await _scheduleDaily(
      id: _bedtimeReminderId,
      hour: bedDt.hour,
      minute: bedDt.minute,
      title: 'Persiapan Tidur',
      body: '15 menit lagi waktu tidurmu. Matikan layar dan rileks sejenak ya.',
      channelId: 'vyra_sleep_alarm',
      channelName: 'Pengingat Tidur & Bangun',
      channelDescription: 'Pengingat waktu tidur dan alarm bangun pagi',
      isAlarm: true,
    );

    await _scheduleDaily(
      id: _wakeAlarmId,
      hour: wakeHour,
      minute: wakeMinute,
      title: 'Selamat Pagi! Waktunya Bangun',
      body: 'Mulai hari dengan segelas air putih dan peregangan ringan.',
      channelId: 'vyra_sleep_alarm',
      channelName: 'Pengingat Tidur & Bangun',
      channelDescription: 'Pengingat waktu tidur dan alarm bangun pagi',
      isAlarm: true,
    );
  }

  static Future<void> cancelSleepReminders() async {
    await _cancelById(_bedtimeReminderId);
    await _cancelById(_wakeAlarmId);
  }

  static Future<void> scheduleMealReminders() async {
    const meals = [
      (
        id: 1401,
        hour: 7,
        minute: 30,
        title: 'Waktunya Sarapan Sehat',
        body: 'Jangan lupa sarapan bergizi dan catat asupanmu di VYRA.',
      ),
      (
        id: 1402,
        hour: 12,
        minute: 30,
        title: 'Waktunya Makan Siang',
        body: 'Jaga energi siangmu dengan menu seimbang tinggi protein & serat.',
      ),
      (
        id: 1403,
        hour: 18,
        minute: 30,
        title: 'Waktunya Makan Malam',
        body: 'Pilih makan malam ringan dan catat kalorimu hari ini.',
      ),
    ];

    for (final meal in meals) {
      await _scheduleDaily(
        id: meal.id,
        hour: meal.hour,
        minute: meal.minute,
        title: meal.title,
        body: meal.body,
        channelId: 'vyra_meal_reminder',
        channelName: 'Pengingat Makan',
        channelDescription: 'Pengingat waktu sarapan, makan siang, dan makan malam',
      );
    }
  }

  static Future<void> cancelMealReminders() async {
    for (final id in _mealReminderIds) {
      await _cancelById(id);
    }
  }

  static int _activityNotificationId(String dateKey, String scheduleId) {
    final key = '$dateKey|$scheduleId';
    var hash = 0;
    for (final code in key.codeUnits) {
      hash = ((hash * 31) + code) & 0x3FFFFFFF;
    }
    return 20000 + (hash % 900000);
  }

  static ({int hour, int minute})? _parseTimeLabel(String timeLabel) {
    final match = RegExp(r'(\d{1,2})[:.](\d{2})').firstMatch(timeLabel);
    if (match == null) return null;
    final hour = int.tryParse(match.group(1) ?? '');
    final minute = int.tryParse(match.group(2) ?? '');
    if (hour == null || minute == null) return null;
    if (hour < 0 || hour > 23 || minute < 0 || minute > 59) return null;
    return (hour: hour, minute: minute);
  }

  static Future<void> scheduleActivityReminder({
    required DateTime date,
    required String dateKey,
    required ScheduleItem item,
  }) async {
    final notifId = _activityNotificationId(dateKey, item.id);
    if (!item.reminderEnabled || item.isCompleted) {
      await _cancelById(notifId);
      return;
    }

    final parsed = _parseTimeLabel(item.timeLabel);
    if (parsed == null) return;

    await initialize();

    final title = 'Alarm Jadwal: ${item.title}';
    final body = item.subtitle.isNotEmpty
        ? item.subtitle
        : 'Jadwalmu pukul ${item.timeLabel} sudah tiba.';

    if (kIsWeb) {
      final scheduled = DateTime(
        date.year,
        date.month,
        date.day,
        parsed.hour,
        parsed.minute,
      );
      if (scheduled.isBefore(DateTime.now())) return;
      _scheduleWebTimer(
        id: notifId,
        scheduledTime: scheduled,
        title: title,
        body: body,
        repeatDaily: false,
      );
      return;
    }

    final scheduled = tz.TZDateTime(
      tz.local,
      date.year,
      date.month,
      date.day,
      parsed.hour,
      parsed.minute,
    );
    if (scheduled.isBefore(tz.TZDateTime.now(tz.local))) {
      return;
    }

    await _zonedScheduleSafe(
      id: notifId,
      title: title,
      body: body,
      scheduledTime: scheduled,
      details: _details(
        channelId: 'vyra_schedule_alarm',
        channelName: 'Alarm Jadwal Aktivitas',
        channelDescription: 'Pengingat jadwal aktivitas harian VYRA',
        isAlarm: true,
      ),
    );
  }

  static Future<void> cancelActivityReminder(
    String dateKey,
    String scheduleId,
  ) async {
    await _cancelById(_activityNotificationId(dateKey, scheduleId));
  }

  static Future<void> syncAllReminders({
    required bool notificationsEnabled,
    required bool waterReminder,
    required bool exerciseReminder,
    required bool sleepReminder,
    required bool mealReminder,
    required int dailyWaterTarget,
    required int dailyExerciseTarget,
    required int exerciseHour,
    required int exerciseMinute,
    required int bedtimeHour,
    required int bedtimeMinute,
    required int wakeHour,
    required int wakeMinute,
  }) async {
    await initialize();

    if (!notificationsEnabled) {
      await _cancelAll();
      return;
    }

    if (waterReminder) {
      await scheduleWaterReminders(dailyTarget: dailyWaterTarget);
    } else {
      await cancelWaterReminders();
    }

    if (exerciseReminder) {
      await scheduleExerciseReminder(
        hour: exerciseHour,
        minute: exerciseMinute,
        targetMinutes: dailyExerciseTarget,
      );
    } else {
      await cancelExerciseReminder();
    }

    if (sleepReminder) {
      await scheduleSleepReminders(
        bedtimeHour: bedtimeHour,
        bedtimeMinute: bedtimeMinute,
        wakeHour: wakeHour,
        wakeMinute: wakeMinute,
      );
    } else {
      await cancelSleepReminders();
    }

    if (mealReminder) {
      await scheduleMealReminders();
    } else {
      await cancelMealReminders();
    }
  }
}
