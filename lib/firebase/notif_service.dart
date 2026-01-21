import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

class NotifService {
  NotifService._();
  static final NotifService instance = NotifService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static const String _channelId = 'deadline_channel';
  static const String _channelName = 'Deadline Reminder';

  /// Default jam pengingat
  static const int _reminderHour = 15;
  static const int _reminderMinute = 59;

  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;

    try {
      print('Initializing notifications...');

      // Initialize timezone
      tzdata.initializeTimeZones();

      // Android initialization
      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');

      // Settings for all platforms
      const initSettings = InitializationSettings(
        android: androidInit,
        iOS: null,
        macOS: null,
        linux: null,
      );

      // Initialize plugin
      await _plugin.initialize(
        initSettings,
        onDidReceiveNotificationResponse: (response) {
          print('Notification clicked: ${response.payload}');
        },
      );

      // Create notification channel (Android 8.0+)
      const channel = AndroidNotificationChannel(
        _channelId,
        _channelName,
        description: 'Notifikasi pengingat deadline note',
        importance: Importance.high,
        enableVibration: true,
        playSound: true,
      );

      final androidPlugin = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();

      if (androidPlugin != null) {
        await androidPlugin.createNotificationChannel(channel);

        // Request permissions
        await androidPlugin.requestNotificationsPermission();
        await androidPlugin.requestExactAlarmsPermission();
      }

      _initialized = true;
      print('Notifications initialized successfully');
    } catch (e) {
      print('Error initializing notifications: $e');
      // Jangan throw error, biarkan aplikasi tetap jalan tanpa notifikasi
    }
  }

  /// Schedule notifikasi untuk note
  Future<void> scheduleForNote({
    required String noteId,
    required String title,
    required DateTime? deadlineDateOnly,
  }) async {
    if (!_initialized) await init();

    await cancelForNote(noteId);
    if (deadlineDateOnly == null) return;

    try {
      final dl = DateTime(
        deadlineDateOnly.year,
        deadlineDateOnly.month,
        deadlineDateOnly.day,
      );

      final hMinus1 = dl.subtract(const Duration(days: 1));

      final tHMinus1Raw = DateTime(
        hMinus1.year,
        hMinus1.month,
        hMinus1.day,
        _reminderHour,
        _reminderMinute,
      );

      final tHRaw = DateTime(
        dl.year,
        dl.month,
        dl.day,
        _reminderHour,
        _reminderMinute,
      );

      final tHMinus1 = _nextValidTime(tHMinus1Raw);
      final tH = _nextValidTime(tHRaw);

      print('Scheduling notifications for note: $title');
      print('H-1: $tHMinus1');
      print('H: $tH');

      await _scheduleAt(
        id: _notifId(noteId, 1),
        when: tHMinus1,
        title: 'Deadline mendekat',
        body: '$title (H-1)',
      );

      await _scheduleAt(
        id: _notifId(noteId, 2),
        when: tH,
        title: 'Deadline hari ini',
        body: title,
      );

      print('Notifications scheduled successfully');
    } catch (e) {
      print('Error scheduling notifications: $e');
    }
  }

  /// Cancel semua notifikasi untuk satu note
  Future<void> cancelForNote(String noteId) async {
    if (!_initialized) await init();

    try {
      await _plugin.cancel(_notifId(noteId, 1));
      await _plugin.cancel(_notifId(noteId, 2));
      print('Cancelled notifications for note: $noteId');
    } catch (e) {
      print('Error cancelling notifications: $e');
    }
  }

  /// Debug: tampilkan notif sekarang
  Future<void> showNow({required String title, required String body}) async {
    if (!_initialized) await init();

    try {
      const details = NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription: 'Notifikasi pengingat deadline note',
          importance: Importance.high,
          priority: Priority.high,
          enableVibration: true,
          playSound: true,
        ),
      );

      await _plugin.show(9999, title, body, details);
      print('Test notification shown: $title');
    } catch (e) {
      print('Error showing test notification: $e');
    }
  }

  // ====== PRIVATE ======

  int _notifId(String noteId, int variant) =>
      noteId.hashCode ^ (variant * 1000003);

  /// Jika waktu target sudah lewat, fallback ke "sekarang + 1 menit"
  DateTime _nextValidTime(DateTime target) {
    final now = DateTime.now();
    if (target.isAfter(now)) return target;
    return now.add(const Duration(minutes: 1));
  }

  Future<void> _scheduleAt({
    required int id,
    required DateTime when,
    required String title,
    required String body,
  }) async {
    try {
      const details = NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription: 'Notifikasi pengingat deadline note',
          importance: Importance.high,
          priority: Priority.high,
          enableVibration: true,
          playSound: true,
        ),
      );

      await _plugin.zonedSchedule(
        id,
        title,
        body,
        tz.TZDateTime.from(when, tz.local),
        details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        payload: 'note_$id',
      );
    } catch (e) {
      print('Error in _scheduleAt: $e');
      // Fallback: tampilkan notifikasi langsung
      const fallbackDetails = NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription: 'Notifikasi pengingat deadline note',
          importance: Importance.high,
          priority: Priority.high,
        ),
      );
      await _plugin.show(id, title, body, fallbackDetails);
    }
  }
}
