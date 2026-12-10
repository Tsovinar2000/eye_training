import 'package:timezone/timezone.dart' as tz;
import 'care_models.dart';

/// Pure wall-clock policy. No diagnosis or medication inference.
class RoutineEngine {
  const RoutineEngine();
  bool quiet(int minute, CarePreferences p) => p.quietStart == p.quietEnd
      ? false
      : p.quietStart < p.quietEnd
      ? minute >= p.quietStart && minute < p.quietEnd
      : minute >= p.quietStart || minute < p.quietEnd;
  bool allowed(
    DateTime time,
    CarePreferences p,
    tz.Location zone, {
    bool medication = false,
  }) {
    final local = tz.TZDateTime.from(time, zone);
    final minute = local.hour * 60 + local.minute;
    final previousWeekday = local.weekday == 1 ? 7 : local.weekday - 1;
    final inWork = p.workStart < p.workEnd
        ? p.weekdays.contains(local.weekday) &&
              minute >= p.workStart &&
              minute < p.workEnd
        : (minute >= p.workStart && p.weekdays.contains(local.weekday)) ||
              (minute < p.workEnd && p.weekdays.contains(previousWeekday));
    return !quiet(minute, p) && (medication || inWork);
  }

  List<RoutineEvent> generate({
    required DateTime now,
    required tz.Location zone,
    required CarePreferences preferences,
    SymptomEntry? latest,
    int days = 7,
  }) {
    final p = preferences;
    if (p.paused) return [];
    final today = tz.TZDateTime.from(now, zone);
    final result = <RoutineEvent>[];
    // Discomfort changes reminder variety, never medication or clinical advice.
    final gentle =
        latest != null && (latest.dryness >= 6 || latest.fatigue >= 6);
    final interval = gentle ? p.interval.clamp(5, 20) : p.interval;
    for (var d = -1; d < days; d++) {
      final day = tz.TZDateTime(zone, today.year, today.month, today.day + d);
      void add(int minute, CareKind kind) {
        final at = tz.TZDateTime(
          zone,
          day.year,
          day.month,
          day.day + minute ~/ 1440,
          (minute % 1440) ~/ 60,
          minute % 60,
        );
        // Reject nonexistent DST wall times, and never create past notifications.
        if (at.hour * 60 + at.minute != minute % 1440 ||
            !at.isAfter(now) ||
            !allowed(at, p, zone, medication: kind == CareKind.medication)) {
          return;
        }
        result.add(
          RoutineEvent(
            id: '${dayKey(at)}:${minute % 1440}:${kind.name}',
            at: at,
            kind: kind,
            instructions: kind == CareKind.medication
                ? p.clinicianInstructions
                : '',
          ),
        );
      }

      final workEnd = p.workEnd > p.workStart ? p.workEnd : p.workEnd + 1440;
      final end = (p.workStart + p.screenHours * 60).clamp(
        p.workStart,
        workEnd,
      );
      if (p.weekdays.contains(day.weekday)) {
        var i = 0;
        for (var m = p.workStart + interval; m < end; m += interval) {
          final kind = p.blink && (gentle ? i % 2 == 1 : i % 3 == 2)
              ? CareKind.blink
              : CareKind.distance;
          add(m, kind);
          i++;
        }
        if (p.relax && end > p.workStart) add(end - 1, CareKind.relax);
        if (p.checkIn) add(workEnd - 1, CareKind.checkIn);
      }
      if (d >= 0 && p.clinicianInstructions.trim().isNotEmpty) {
        for (final minute in p.medicationTimes.toSet()) {
          add(minute, CareKind.medication);
        }
      }
    }
    result.sort((a, b) => a.at.compareTo(b.at));
    return result;
  }
}

class ProgressSummary {
  ProgressSummary({
    required CareData data,
    required DateTime start,
    required DateTime end,
    required DateTime now,
    required tz.Location zone,
  }) {
    final startDay = dayKey(tz.TZDateTime.from(start, zone));
    final localEnd = tz.TZDateTime.from(end, zone);
    final exclusiveEnd = tz.TZDateTime(
      zone,
      localEnd.year,
      localEnd.month,
      localEnd.day + 1,
    );
    final endDay = dayKey(tz.TZDateTime.from(end, zone));
    entries =
        data.entries
            .where(
              (v) =>
                  v.day.compareTo(startDay) >= 0 &&
                  v.day.compareTo(endDay) <= 0,
            )
            .toList()
          ..sort((a, b) => a.day.compareTo(b.day));
    breaks = data.breaks
        .where((v) => !v.isBefore(start) && v.isBefore(exclusiveEnd))
        .length;
    final due = data.events
        .where(
          (v) =>
              v.kind != CareKind.medication &&
              !v.at.isBefore(start) &&
              v.at.isBefore(exclusiveEnd) &&
              !v.at.isAfter(now),
        )
        .toList();
    planned = due.length;
    completed = due.where((v) => v.completedAt != null && !v.skipped).length;
  }
  late final List<SymptomEntry> entries;
  late final int breaks, planned, completed;
  double? get adherence => planned == 0 ? null : completed / planned;
  double? get dryness => entries.isEmpty
      ? null
      : entries.map((e) => e.dryness).reduce((a, b) => a + b) / entries.length;
  double? get fatigue => entries.isEmpty
      ? null
      : entries.map((e) => e.fatigue).reduce((a, b) => a + b) / entries.length;
}
