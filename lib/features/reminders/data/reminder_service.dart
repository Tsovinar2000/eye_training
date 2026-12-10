import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as data;
import 'package:timezone/timezone.dart' as tz;
import '../../care/domain/care_models.dart';

abstract interface class ReminderService {
  Future<tz.Location> location();
  Future<bool> permission({bool request = false});
  Future<void> replace(List<RoutineEvent> events, String language);
  Future<void> cancel();
}

class LocalReminderService implements ReminderService {
  final plugin = FlutterLocalNotificationsPlugin();
  bool initialized = false;
  VoidCallback? onTap;
  bool launchRequested = false;
  bool get supported =>
      !kIsWeb &&
      [
        TargetPlatform.android,
        TargetPlatform.iOS,
      ].contains(defaultTargetPlatform);
  Future<void> initialize() async {
    if (initialized || !supported) return;
    await plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_stat_eye'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
      onDidReceiveNotificationResponse: (_) {
        if (onTap != null) {
          onTap!();
        } else {
          launchRequested = true;
        }
      },
    );
    launchRequested =
        (await plugin.getNotificationAppLaunchDetails())
            ?.didNotificationLaunchApp ??
        false;
    initialized = true;
  }

  @override
  Future<tz.Location> location() async {
    data.initializeTimeZones();
    if (!supported) return tz.UTC;
    final info = await FlutterTimezone.getLocalTimezone();
    if (['UTC', 'Etc/UTC', 'GMT', 'Etc/GMT'].contains(info.identifier)) {
      return tz.UTC;
    }
    return tz.getLocation(info.identifier);
  }

  @override
  Future<bool> permission({bool request = false}) async {
    if (!supported) return false;
    await initialize();
    final android = plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android != null) {
      if (request) {
        return await android.requestNotificationsPermission() ?? false;
      }
      return await android.areNotificationsEnabled() ?? false;
    }
    final ios = plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    if (request) {
      return await ios?.requestPermissions(
            alert: true,
            sound: true,
            badge: false,
          ) ??
          false;
    }
    return (await ios?.checkPermissions())?.isEnabled ?? false;
  }

  @override
  Future<void> cancel() async {
    if (!supported) return;
    await initialize();
    await plugin.cancelAll();
  }

  @override
  Future<void> replace(List<RoutineEvent> events, String language) async {
    if (!supported) return;
    await initialize();
    await cancel();
    if (events.isEmpty) return;
    final zone = await location();
    final body = switch (language) {
      'hy' => 'Ձեր ամենօրյա խնամքի հիշեցումը։ Բացեք ծրագիրը։',
      'ru' => 'Напоминание о ежедневном уходе. Откройте приложение.',
      _ => 'Your daily care reminder. Open the app when convenient.',
    };
    for (var i = 0; i < events.length && i < 60; i++) {
      final event = events[i];
      if (!event.at.isAfter(DateTime.now())) continue;
      await plugin.zonedSchedule(
        id: 1000 + i,
        scheduledDate: tz.TZDateTime.from(event.at, zone),
        title: 'EyeCare AI',
        body: body,
        payload: event.id,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'eyecare_daily_v1',
            'Daily care',
            channelDescription: 'User-configured wellness reminders',
            importance: Importance.defaultImportance,
            priority: Priority.defaultPriority,
          ),
          iOS: DarwinNotificationDetails(
            presentAlert: true,
            presentSound: true,
          ),
        ),
      );
    }
  }
}
