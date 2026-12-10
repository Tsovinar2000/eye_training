import 'package:flutter_test/flutter_test.dart';
import 'package:eye_training/features/care/domain/care_models.dart';
import 'package:eye_training/features/care/presentation/care_cubit.dart';
import 'support/care_fakes.dart';

void main() {
  final now = DateTime.utc(2026, 11, 5, 10);
  SymptomEntry entry({int dryness = 4}) => SymptomEntry(
    day: '2026-11-05',
    recordedAt: now,
    dryness: dryness,
    blur: 2,
    fatigue: 5,
    headache: 0,
    eye: 'both',
    screenHours: 6,
    notes: 'Self report',
  );
  test(
    'consent required; editing replaces a daily record and delete works',
    () async {
      final cubit = await testCare();
      expect(await cubit.saveEntry(entry()), isFalse);
      await cubit.consent(true);
      expect(await cubit.saveEntry(entry()), isTrue);
      await cubit.saveEntry(entry(dryness: 7));
      expect(cubit.state.data.entries.length, 1);
      expect(cubit.state.data.entries.single.dryness, 7);
      await cubit.deleteEntry('2026-11-05');
      expect(cubit.state.data.entries, isEmpty);
    },
  );
  test(
    'withdrawal erases health records and medication instructions and alerts',
    () async {
      final reminders = FakeReminders();
      final cubit = await testCare(
        reminders: reminders,
        initial: CareData(
          consent: true,
          entries: [entry()],
          preferences: CarePreferences(
            notifications: true,
            clinicianInstructions: 'Entered instructions',
            medicationTimes: [660],
          ),
        ),
      );
      await cubit.consent(false);
      expect(cubit.state.data.entries, isEmpty);
      expect(cubit.state.data.preferences.medicationTimes, isEmpty);
      expect(cubit.state.data.preferences.clinicianInstructions, isEmpty);
      expect(
        cubit.state.data.events.any((e) => e.kind == CareKind.medication),
        isFalse,
      );
      expect(
        reminders.queued.any((e) => e.kind == CareKind.medication),
        isFalse,
      );
    },
  );
  test('legacy defaults survive storage-load retries', () async {
    final repo = MemoryCareRepository()..fail = true;
    final cubit = CareCubit(repo, FakeReminders(), clock: () => now);
    addTearDown(cubit.close);
    await cubit.load(screenHours: 9, interval: 45);
    repo.fail = false;
    await cubit.load();
    expect(cubit.state.data.preferences.screenHours, 9);
    expect(cubit.state.data.preferences.interval, 45);
  });
  test(
    'failed writes retain stored and in-memory data and permit retry',
    () async {
      final repo = MemoryCareRepository();
      final cubit = CareCubit(repo, FakeReminders(), clock: () => now);
      addTearDown(cubit.close);
      await cubit.load();
      await cubit.consent(true);
      repo.fail = true;
      expect(await cubit.saveEntry(entry()), isFalse);
      expect(cubit.state.data.entries, isEmpty);
      expect(repo.value.entries, isEmpty);
      expect(cubit.state.error, 'saveError');
      repo.fail = false;
      expect(await cubit.saveEntry(entry()), isTrue);
    },
  );
  test(
    'corrupt/unavailable startup store cannot be overwritten by consent or preferences',
    () async {
      final repo = MemoryCareRepository()..fail = true;
      final cubit = CareCubit(repo, FakeReminders());
      addTearDown(cubit.close);
      await cubit.load();
      expect(cubit.state.error, 'storageError');
      expect(await cubit.consent(true), isFalse);
      expect(await cubit.savePreferences(CarePreferences()), isFalse);
    },
  );
  test(
    'refresh does not duplicate tasks or alerts, queue capped to 60, pause cancels',
    () async {
      final reminders = FakeReminders();
      final cubit = await testCare(
        reminders: reminders,
        initial: CareData(
          preferences: CarePreferences(notifications: true, interval: 5),
        ),
      );
      final ids = cubit.state.data.events.map((e) => e.id).toList();
      await cubit.refresh();
      expect(cubit.state.data.events.map((e) => e.id), ids);
      expect(reminders.queued.length, 60);
      expect(reminders.queued.map((e) => e.id).toSet().length, 60);
      await cubit.savePreferences(
        cubit.state.data.preferences.change({'paused': true}),
      );
      expect(reminders.queued, isEmpty);
    },
  );
  test(
    'permission denial keeps routine usable and schedules no notifications',
    () async {
      final reminders = FakeReminders()..granted = false;
      final cubit = await testCare(reminders: reminders);
      await cubit.savePreferences(
        cubit.state.data.preferences.change({'notifications': true}),
      );
      expect(reminders.permissionRequests, 1);
      expect(cubit.state.permission, isFalse);
      expect(reminders.queued, isEmpty);
      expect(cubit.state.data.events, isNotEmpty);
    },
  );
  test(
    'snooze moves a reminder to permitted time and survives refresh',
    () async {
      final reminders = FakeReminders();
      final cubit = await testCare(
        reminders: reminders,
        initial: CareData(preferences: CarePreferences(notifications: true)),
      );
      final event = cubit.state.data.events.first;
      await cubit.snooze(event.id);
      final moved = cubit.state.data.events.firstWhere((e) => e.id == event.id);
      expect(moved.at, now.add(const Duration(minutes: 10)));
      await cubit.refresh();
      expect(
        cubit.state.data.events.firstWhere((e) => e.id == event.id).at,
        moved.at,
      );
      expect(reminders.queued.where((e) => e.id == event.id).length, 1);
    },
  );
  test(
    'changing timezone reschedules future tasks in new local wall clock',
    () async {
      final reminders = FakeReminders();
      final cubit = await testCare(reminders: reminders);
      reminders.zoneName = 'Asia/Yerevan';
      await cubit.refresh();
      expect(cubit.state.data.zoneName, 'Asia/Yerevan');
      expect(
        cubit.state.data.events
            .where((e) => e.at.isAfter(now))
            .every((e) => e.at.timeZoneOffset.inHours == 4),
        isTrue,
      );
    },
  );
  test('native scheduling error does not discard a saved check-in', () async {
    final reminders = FakeReminders();
    final cubit = await testCare(reminders: reminders);
    await cubit.consent(true);
    reminders.fail = true;
    expect(await cubit.saveEntry(entry()), isTrue);
    expect(cubit.state.data.entries.length, 1);
    expect(cubit.state.reminderError, 'reminderError');
  });
  test(
    'completed routine status is idempotent and breaks have timestamps',
    () async {
      final cubit = await testCare();
      final event = cubit.state.data.events.firstWhere(
        (e) => e.kind == CareKind.distance,
      );
      await cubit.recordBreak(eventId: event.id);
      await cubit.complete(event.id);
      expect(cubit.state.data.breaks, [now]);
      expect(
        cubit.state.data.events
            .where((e) => e.id == event.id && e.completedAt != null)
            .length,
        1,
      );
    },
  );
  test(
    'all care data deletion cancels queued alerts and removes history',
    () async {
      final reminders = FakeReminders();
      final cubit = await testCare(
        reminders: reminders,
        initial: CareData(
          consent: true,
          entries: [entry()],
          preferences: CarePreferences(notifications: true),
        ),
      );
      expect(reminders.queued, isNotEmpty);
      expect(await cubit.deleteAll(), isTrue);
      expect(reminders.queued, isEmpty);
      expect(cubit.state.data.entries, isEmpty);
    },
  );
}
