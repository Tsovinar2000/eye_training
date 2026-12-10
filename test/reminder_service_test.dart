import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:eye_training/features/reminders/data/reminder_service.dart';
import 'package:eye_training/features/care/domain/care_models.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const notifications = MethodChannel(
    'dexterous.com/flutter/local_notifications',
  );
  const timezone = MethodChannel('flutter_timezone');
  final calls = <MethodCall>[];
  setUp(() {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    IOSFlutterLocalNotificationsPlugin.registerWith();
    calls.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(notifications, (call) async {
          calls.add(call);
          return switch (call.method) {
            'initialize' => true,
            'getNotificationAppLaunchDetails' => {
              'notificationLaunchedApp': false,
            },
            'checkPermissions' => {'isEnabled': true},
            'requestPermissions' => true,
            _ => null,
          };
        });
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(timezone, (_) async => 'UTC');
  });
  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(notifications, null);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(timezone, null);
  });
  test(
    'permission is requested only explicitly and UTC alias is accepted',
    () async {
      final service = LocalReminderService();
      await service.initialize();
      final init =
          calls.firstWhere((c) => c.method == 'initialize').arguments as Map;
      expect(init['requestAlertPermission'], isFalse);
      expect(await service.permission(), isTrue);
      expect(calls.where((c) => c.method == 'requestPermissions'), isEmpty);
      expect(await service.permission(request: true), isTrue);
      expect((await service.location()).name, 'Etc/UTC');
    },
  );
  test(
    'rescheduling cancels old native queue, caps size, and uses generic text',
    () async {
      final service = LocalReminderService();
      final events = [
        for (var i = 0; i < 75; i++)
          RoutineEvent(
            id: 'event-$i',
            at: DateTime.now().add(Duration(hours: 1, minutes: i)),
            kind: CareKind.medication,
            instructions: 'Sensitive medication notes',
          ),
      ];
      await service.replace(events, 'hy');
      final scheduled = calls
          .where((c) => c.method == 'zonedSchedule')
          .toList();
      expect(scheduled.length, 60);
      expect(
        scheduled.map((c) => (c.arguments as Map)['id']).toSet().length,
        60,
      );
      expect(
        (scheduled.first.arguments as Map)['body'],
        isNot(contains('Sensitive')),
      );
      expect(
        calls.indexWhere((c) => c.method == 'cancelAll'),
        lessThan(calls.indexWhere((c) => c.method == 'zonedSchedule')),
      );
      calls.clear();
      await service.replace([], 'en');
      expect(calls.where((c) => c.method == 'cancelAll').length, 1);
      expect(calls.where((c) => c.method == 'zonedSchedule'), isEmpty);
    },
  );
}
