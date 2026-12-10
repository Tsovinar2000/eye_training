import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest.dart' as data;
import 'package:timezone/timezone.dart' as tz;
import 'package:eye_training/features/care/domain/care_models.dart';
import 'package:eye_training/features/care/domain/routine_engine.dart';

void main() {
  const engine = RoutineEngine();
  setUpAll(data.initializeTimeZones);
  test('deterministic IDs, workday bounds, screen window and quiet hours', () {
    final p = CarePreferences(
      workStart: 540,
      workEnd: 1020,
      quietStart: 600,
      quietEnd: 660,
      screenHours: 3,
    );
    final now = DateTime.utc(2026, 11, 5, 8);
    final first = engine.generate(now: now, zone: tz.UTC, preferences: p);
    final second = engine.generate(now: now, zone: tz.UTC, preferences: p);
    expect(first.map((e) => e.id), second.map((e) => e.id));
    expect(first.map((e) => e.id).toSet().length, first.length);
    for (final e in first) {
      expect(engine.allowed(e.at, p, tz.UTC), isTrue);
      expect(e.at.isAfter(now), isTrue);
      if (e.kind == CareKind.distance || e.kind == CareKind.blink) {
        expect(e.at.hour, lessThan(12));
      }
    }
  });
  test('overnight quiet hours and paused state', () {
    final p = CarePreferences(
      workStart: 0,
      workEnd: 1440,
      screenHours: 24,
      weekdays: [1, 2, 3, 4, 5, 6, 7],
      quietStart: 1320,
      quietEnd: 480,
    );
    final events = engine.generate(
      now: DateTime.utc(2026, 11, 5),
      zone: tz.UTC,
      preferences: p,
    );
    expect(events, isNotEmpty);
    expect(events.every((e) => e.at.hour >= 8 && e.at.hour < 22), isTrue);
    expect(
      engine.generate(
        now: DateTime.utc(2026, 11, 5),
        zone: tz.UTC,
        preferences: p.change({'paused': true}),
      ),
      isEmpty,
    );
  });
  test(
    'no medication inference; explicit instructions and unique times required',
    () {
      expect(
        () => CarePreferences(medicationTimes: [600]),
        throwsArgumentError,
      );
      final normal = engine.generate(
        now: DateTime.utc(2026, 11, 5),
        zone: tz.UTC,
        preferences: CarePreferences(),
      );
      expect(normal.where((e) => e.kind == CareKind.medication), isEmpty);
      final p = CarePreferences(
        clinicianInstructions: 'My clinician instructions',
        medicationTimes: [600, 600],
      );
      final explicit = engine
          .generate(
            now: DateTime.utc(2026, 11, 5),
            zone: tz.UTC,
            preferences: p,
            days: 1,
          )
          .where((e) => e.kind == CareKind.medication)
          .toList();
      expect(explicit.length, 1);
      expect(explicit.single.instructions, 'My clinician instructions');
    },
  );
  test(
    'DST spring gap is rejected and calendar days stay at local wall time',
    () {
      final zone = tz.getLocation('America/New_York');
      final p = CarePreferences(
        workStart: 0,
        workEnd: 1440,
        weekdays: [1, 2, 3, 4, 5, 6, 7],
        quietStart: 0,
        quietEnd: 0,
        screenHours: 0,
        checkIn: false,
        relax: false,
        clinicianInstructions: 'Entered instructions',
        medicationTimes: [150, 540],
      );
      final events = engine.generate(
        now: tz.TZDateTime(zone, 2026, 3, 7),
        zone: zone,
        preferences: p,
        days: 3,
      );
      expect(
        events.where((e) => dayKey(e.at) == '2026-03-08' && e.at.hour == 2),
        isEmpty,
      );
      final morning = events.where((e) => e.at.hour == 9).toList();
      expect(morning.length, 3);
      expect(morning[1].at.timeZoneOffset, const Duration(hours: -4));
    },
  );
  test('DST fall overlap produces a single reminder per wall-clock ID', () {
    final zone = tz.getLocation('America/New_York');
    final p = CarePreferences(
      weekdays: [7],
      quietStart: 0,
      quietEnd: 0,
      clinicianInstructions: 'Entered instructions',
      medicationTimes: [90],
    );
    final events = engine
        .generate(
          now: tz.TZDateTime(zone, 2026, 11, 1),
          zone: zone,
          preferences: p,
          days: 1,
        )
        .where((e) => e.kind == CareKind.medication)
        .toList();
    expect(events.length, 1);
    expect(events.single.at.hour, 1);
  });
  test(
    'recent discomfort adjusts wellness variety without altering medications',
    () {
      final p = CarePreferences(interval: 60);
      final now = DateTime.utc(2026, 11, 5, 8);
      final entry = SymptomEntry(
        day: '2026-11-05',
        recordedAt: now,
        dryness: 8,
        blur: 0,
        fatigue: 2,
        headache: 0,
        eye: 'both',
        screenHours: 8,
      );
      final normal = engine.generate(
        now: now,
        zone: tz.UTC,
        preferences: p,
        days: 1,
      );
      final gentle = engine.generate(
        now: now,
        zone: tz.UTC,
        preferences: p,
        latest: entry,
        days: 1,
      );
      expect(gentle.length, greaterThan(normal.length));
      expect(gentle.any((e) => e.kind == CareKind.blink), isTrue);
      expect(gentle.any((e) => e.kind == CareKind.medication), isFalse);
    },
  );
  test('missing symptom days excluded; future routine tasks not due', () {
    final now = DateTime.utc(2026, 11, 5, 12);
    final data = CareData(
      entries: [
        SymptomEntry(
          day: '2026-11-05',
          recordedAt: now,
          dryness: 8,
          blur: 1,
          fatigue: 4,
          headache: 0,
          eye: 'both',
          screenHours: 8,
        ),
      ],
      events: [
        RoutineEvent(
          id: 'past',
          at: now.subtract(const Duration(hours: 1)),
          kind: CareKind.distance,
          completedAt: now,
        ),
        RoutineEvent(
          id: 'future',
          at: now.add(const Duration(hours: 1)),
          kind: CareKind.blink,
        ),
      ],
    );
    final result = ProgressSummary(
      data: data,
      start: DateTime.utc(2026, 10, 30),
      end: DateTime.utc(2026, 11, 5),
      now: now,
      zone: tz.UTC,
    );
    expect(result.dryness, 8);
    expect(result.entries.length, 1);
    expect(result.planned, 1);
    expect(result.adherence, 1);
  });
  test(
    'overnight shifts follow start-day workdays and include after midnight',
    () {
      final p = CarePreferences(
        workStart: 1320,
        workEnd: 360,
        screenHours: 8,
        quietStart: 0,
        quietEnd: 0,
        weekdays: [4],
      );
      final events = engine.generate(
        now: DateTime.utc(2026, 11, 6, 0, 1),
        zone: tz.UTC,
        preferences: p,
        days: 1,
      );
      expect(events, isNotEmpty);
      expect(events.every((e) => e.at.day == 6 && e.at.hour < 6), isTrue);
      expect(
        events.any(
          (e) =>
              e.kind == CareKind.checkIn && e.at.hour == 5 && e.at.minute == 59,
        ),
        isTrue,
      );
      expect(engine.allowed(DateTime.utc(2026, 11, 6, 7), p, tz.UTC), isFalse);
    },
  );
  test('invalid dates and severities rejected', () {
    for (final day in ['2026-02-30', 'bad']) {
      expect(
        () => SymptomEntry(
          day: day,
          recordedAt: DateTime.now(),
          dryness: 0,
          blur: 0,
          fatigue: 0,
          headache: 0,
          eye: 'both',
          screenHours: 1,
        ),
        throwsA(anything),
      );
    }
    expect(
      () => SymptomEntry(
        day: '2026-11-05',
        recordedAt: DateTime.now(),
        dryness: 11,
        blur: 0,
        fatigue: 0,
        headache: 0,
        eye: 'both',
        screenHours: 1,
      ),
      throwsArgumentError,
    );
  });
}
