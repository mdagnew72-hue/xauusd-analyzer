import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class NotificationService {
  static final NotificationService instance = NotificationService._internal();
  final FlutterLocalNotificationsPlugin _notifications = FlutterLocalNotificationsPlugin();

  NotificationService._internal();

  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;

    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const InitializationSettings initializationSettings = InitializationSettings(
      android: initializationSettingsAndroid,
    );

    await _notifications.initialize(initializationSettings);
    _initialized = true;
  }

  Future<void> showSignalNotification({
    required String title,
    required String body,
  }) async {
    try {
      const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
        'xauusd_signals_channel',
        'XAUUSD Trading Signals',
        channelDescription: 'Notifications for new BUY and SELL trading signals',
        importance: Importance.max,
        priority: Priority.high,
        ticker: 'New Trading Signal',
      );

      const NotificationDetails platformDetails = NotificationDetails(
        android: androidDetails,
      );

      await _notifications.show(
        DateTime.now().millisecond,
        title,
        body,
        platformDetails,
      );
    } catch (_) {}
  }
}
