import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:timezone/timezone.dart' as tz;
import '../domain/care_models.dart';
import '../domain/routine_engine.dart';
import '../../reminders/data/reminder_service.dart';

class CareState {
  CareState({
    CareData? data,
    this.loading = false,
    this.error,
    this.reminderError,
    this.permission = false,
    this.scheduled = 0,
    this.coverage,
  }) : data = data ?? CareData();
  final CareData data;
  final bool loading, permission;
  final String? error, reminderError;
  final int scheduled;
  final DateTime? coverage;
}

class CareCubit extends Cubit<CareState> {
  CareCubit(this.repository, this.reminders, {DateTime Function()? clock})
    : clock = clock ?? DateTime.now,
      super(CareState(loading: true));
  final CareRepository repository;
  final ReminderService reminders;
  final DateTime Function() clock;
  final engine = const RoutineEngine();
  tz.Location zone = tz.UTC;
  bool _loaded = false;
  int _legacyScreenHours = 6, _legacyInterval = 20;
  bool _busy = false;
  CareState next(
    CareData data, {
    bool loading = false,
    String? error,
    String? reminderError,
  }) => CareState(
    data: data,
    loading: loading,
    error: error,
    reminderError: reminderError,
    permission: state.permission,
    scheduled: state.scheduled,
    coverage: state.coverage,
  );
  Future<void> load({int? screenHours, int? interval}) async {
    _legacyScreenHours = screenHours ?? _legacyScreenHours;
    _legacyInterval = interval ?? _legacyInterval;
    if (_busy) return;
    _busy = true;
    _loaded = false;
    emit(next(state.data, loading: true));
    try {
      var data = await repository.load();
      if (!data.initialized) {
        data = data.copyWith(
          preferences: data.preferences.change({
            'screenHours': _legacyScreenHours,
            'interval': _legacyInterval,
          }),
          initialized: true,
        );
      }
      _loaded = true;
      emit(next(data));
    } catch (_) {
      emit(next(state.data, error: 'storageError'));
    }
    _busy = false;
    if (state.error == null) await refresh();
  }

  SymptomEntry? latest(CareData data) {
    final entries =
        data.entries
            .where(
              (v) =>
                  v.day.compareTo(dayKey(tz.TZDateTime.from(clock(), zone))) <=
                  0,
            )
            .toList()
          ..sort((a, b) => b.day.compareTo(a.day));
    if (entries.isEmpty) return null;
    final today = tz.TZDateTime.from(clock(), zone);
    final date = DateTime.parse(entries.first.day);
    if (DateTime.utc(
          today.year,
          today.month,
          today.day,
        ).difference(DateTime.utc(date.year, date.month, date.day)).inDays >
        7) {
      return null;
    }
    return entries.first;
  }

  CareData plan(CareData data, {bool reset = false}) {
    final now = clock();
    final generated = engine.generate(
      now: now,
      zone: zone,
      preferences: data.preferences,
      latest: latest(data),
    );
    final old = {for (final e in data.events) e.id: e};
    final history = data.events
        .where((e) => !e.at.isAfter(now) || e.completedAt != null)
        .toList();
    final ids = history.map((e) => e.id).toSet();
    for (final event in generated) {
      if (ids.add(event.id)) {
        history.add(!reset && old[event.id] != null ? old[event.id]! : event);
      }
    }
    history.sort((a, b) => a.at.compareTo(b.at));
    return data.copyWith(events: history, zoneName: zone.name);
  }

  Future<void> syncReminders() async {
    try {
      final granted = await reminders.permission();
      final p = state.data.preferences;
      final future = state.data.events
          .where(
            (e) =>
                e.completedAt == null &&
                e.at.isAfter(clock()) &&
                engine.allowed(
                  e.at,
                  p,
                  zone,
                  medication: e.kind == CareKind.medication,
                ),
          )
          .take(60)
          .toList();
      final enabled = granted && p.notifications && !p.paused;
      await reminders.replace(enabled ? future : [], p.language);
      emit(
        CareState(
          data: state.data,
          permission: granted,
          scheduled: enabled ? future.length : 0,
          coverage: enabled && future.isNotEmpty ? future.last.at : null,
        ),
      );
    } catch (_) {
      emit(CareState(data: state.data, reminderError: 'reminderError'));
    }
  }

  Future<void> refresh() async {
    if (_busy || state.loading || state.error != null) return;
    _busy = true;
    try {
      zone = await reminders.location();
      final reset = state.data.zoneName != zone.name;
      final data = plan(state.data, reset: reset);
      await repository.save(data);
      emit(next(data));
      await syncReminders();
    } catch (_) {
      emit(next(state.data, reminderError: 'reminderError'));
    }
    _busy = false;
  }

  Future<bool> mutate(
    CareData Function(CareData) update, {
    bool replan = false,
  }) async {
    if (_busy || state.loading || !_loaded) return false;
    _busy = true;
    final previous = state.data;
    emit(next(previous, loading: true));
    try {
      var data = update(previous);
      if (replan) data = plan(data, reset: true);
      await repository.save(data);
      emit(next(data));
      await syncReminders();
      _busy = false;
      return true;
    } catch (_) {
      emit(next(previous, error: 'saveError'));
      // A failed mutation is retryable; existing data stays available.
      _busy = false;
      return false;
    }
  }

  void clearError() {
    if (!state.loading && _loaded) emit(next(state.data));
  }

  Future<bool> saveEntry(SymptomEntry entry) async {
    if (!state.data.consent) return false;
    clearError();
    return mutate(
      (d) => d.copyWith(
        entries: [...d.entries.where((e) => e.day != entry.day), entry],
        events: d.events
            .map(
              (e) =>
                  e.kind == CareKind.checkIn &&
                      dayKey(tz.TZDateTime.from(e.at, zone)) == entry.day
                  ? e.complete(clock())
                  : e,
            )
            .toList(),
      ),
      replan: true,
    );
  }

  Future<bool> deleteEntry(String day) {
    clearError();
    return mutate(
      (d) => d.copyWith(entries: d.entries.where((e) => e.day != day).toList()),
      replan: true,
    );
  }

  Future<bool> consent(bool value) {
    clearError();
    return mutate(
      (d) => d.copyWith(
        consent: value,
        entries: value ? d.entries : [],
        events: value
            ? d.events
            : d.events.where((e) => e.kind != CareKind.medication).toList(),
        preferences: value
            ? d.preferences
            : d.preferences.change({
                'clinicianInstructions': '',
                'medicationTimes': [],
              }),
      ),
      replan: true,
    );
  }

  Future<bool> savePreferences(CarePreferences preferences) async {
    clearError();
    if (!state.data.consent &&
        (preferences.medicationTimes.isNotEmpty ||
            preferences.clinicianInstructions.isNotEmpty)) {
      return false;
    }
    if (preferences.notifications && !state.data.preferences.notifications) {
      try {
        await reminders.permission(request: true);
      } catch (_) {
        /* Status is surfaced during reconciliation. */
      }
    }
    return mutate((d) => d.copyWith(preferences: preferences), replan: true);
  }

  Future<bool> complete(String id, {bool skipped = false}) {
    clearError();
    return mutate(
      (d) => d.copyWith(
        events: d.events
            .map(
              (e) => e.id == id && e.completedAt == null
                  ? e.complete(clock(), skipped: skipped)
                  : e,
            )
            .toList(),
      ),
    );
  }

  Future<bool> recordBreak({String? eventId}) {
    clearError();
    return mutate((d) {
      final now = clock();
      final eligible = d.events
          .where(
            (e) =>
                (e.kind == CareKind.distance || e.kind == CareKind.relax) &&
                e.completedAt == null &&
                (eventId == null
                    ? e.at.difference(now).inMinutes.abs() <= 10
                    : e.id == eventId),
          )
          .toList();
      final id = eligible.isEmpty ? null : eligible.first.id;
      return d.copyWith(
        breaks: [...d.breaks, now],
        events: d.events.map((e) => e.id == id ? e.complete(now) : e).toList(),
      );
    });
  }

  Future<bool> snooze(String id) {
    clearError();
    return mutate((d) {
      final event = d.events.firstWhere((e) => e.id == id);
      if (event.completedAt != null) throw StateError('Already completed');
      var time = clock().add(const Duration(minutes: 10));
      var attempts = 0;
      while (!engine.allowed(
            time,
            d.preferences,
            zone,
            medication: event.kind == CareKind.medication,
          ) &&
          attempts++ < 10080) {
        time = time.add(const Duration(minutes: 1));
      }
      if (attempts >= 10080) throw StateError('No permitted reminder time');
      return d.copyWith(
        events: d.events.map((e) => e.id == id ? e.move(time) : e).toList()
          ..sort((a, b) => a.at.compareTo(b.at)),
      );
    });
  }

  Future<bool> deleteAll() async {
    if (_busy) return false;
    _busy = true;
    emit(next(state.data, loading: true));
    try {
      await reminders.cancel();
      await repository.delete();
      emit(CareState());
      _busy = false;
      return true;
    } catch (_) {
      emit(next(state.data, error: 'saveError'));
      _busy = false;
      return false;
    }
  }
}
