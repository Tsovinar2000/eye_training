import 'package:flutter/foundation.dart';

String dayKey(DateTime value) =>
    '${value.year}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';

enum CareKind { distance, blink, relax, checkIn, medication }

@immutable
class SymptomEntry {
  SymptomEntry({
    required this.day,
    required this.recordedAt,
    required this.dryness,
    required this.blur,
    required this.fatigue,
    required this.headache,
    required this.eye,
    required this.screenHours,
    this.notes = '',
  }) {
    if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(day) ||
        dayKey(DateTime.parse(day)) != day ||
        [dryness, blur, fatigue, headache].any((v) => v < 0 || v > 10) ||
        !['left', 'right', 'both'].contains(eye) ||
        !screenHours.isFinite ||
        screenHours < 0 ||
        screenHours > 24 ||
        notes.length > 2000) {
      throw ArgumentError('Invalid symptom entry');
    }
  }
  final String day, eye, notes;
  final DateTime recordedAt;
  final int dryness, blur, fatigue, headache;
  final double screenHours;
  Map<String, dynamic> toJson() => {
    'day': day,
    'recordedAt': recordedAt.toUtc().toIso8601String(),
    'dryness': dryness,
    'blur': blur,
    'fatigue': fatigue,
    'headache': headache,
    'eye': eye,
    'screenHours': screenHours,
    'notes': notes,
  };
  factory SymptomEntry.fromJson(Map<String, dynamic> j) => SymptomEntry(
    day: j['day'] as String,
    recordedAt: DateTime.parse(j['recordedAt'] as String),
    dryness: j['dryness'] as int,
    blur: j['blur'] as int,
    fatigue: j['fatigue'] as int,
    headache: j['headache'] as int,
    eye: j['eye'] as String,
    screenHours: (j['screenHours'] as num).toDouble(),
    notes: j['notes'] as String? ?? '',
  );
}

@immutable
class CarePreferences {
  CarePreferences({
    this.workStart = 540,
    this.workEnd = 1020,
    this.quietStart = 1320,
    this.quietEnd = 480,
    this.interval = 20,
    this.screenHours = 6,
    this.weekdays = const [1, 2, 3, 4, 5],
    this.blink = true,
    this.relax = true,
    this.checkIn = true,
    this.notifications = false,
    this.paused = false,
    this.language = 'en',
    this.clinicianInstructions = '',
    this.medicationTimes = const [],
  }) {
    if (workStart < 0 ||
        workEnd > 1440 ||
        workStart >= 1440 ||
        workEnd < 0 ||
        workStart == workEnd ||
        interval < 5 ||
        interval > 120 ||
        quietStart < 0 ||
        quietStart >= 1440 ||
        quietEnd < 0 ||
        quietEnd >= 1440 ||
        screenHours < 0 ||
        screenHours > 24 ||
        weekdays.any((v) => v < 1 || v > 7) ||
        !['en', 'hy', 'ru'].contains(language) ||
        medicationTimes.any((v) => v < 0 || v >= 1440) ||
        (medicationTimes.isNotEmpty && clinicianInstructions.trim().isEmpty)) {
      throw ArgumentError('Invalid care preferences');
    }
  }
  final int workStart, workEnd, quietStart, quietEnd, interval, screenHours;
  final List<int> weekdays, medicationTimes;
  final bool blink, relax, checkIn, notifications, paused;
  final String language, clinicianInstructions;
  Map<String, dynamic> toJson() => {
    'workStart': workStart,
    'workEnd': workEnd,
    'quietStart': quietStart,
    'quietEnd': quietEnd,
    'interval': interval,
    'screenHours': screenHours,
    'weekdays': weekdays,
    'blink': blink,
    'relax': relax,
    'checkIn': checkIn,
    'notifications': notifications,
    'paused': paused,
    'language': language,
    'clinicianInstructions': clinicianInstructions,
    'medicationTimes': medicationTimes,
  };
  factory CarePreferences.fromJson(Map<String, dynamic> j) => CarePreferences(
    workStart: j['workStart'] as int? ?? 540,
    workEnd: j['workEnd'] as int? ?? 1020,
    quietStart: j['quietStart'] as int? ?? 1320,
    quietEnd: j['quietEnd'] as int? ?? 480,
    interval: j['interval'] as int? ?? 20,
    screenHours: j['screenHours'] as int? ?? 6,
    weekdays: (j['weekdays'] as List? ?? [1, 2, 3, 4, 5]).cast<int>(),
    blink: j['blink'] as bool? ?? true,
    relax: j['relax'] as bool? ?? true,
    checkIn: j['checkIn'] as bool? ?? true,
    notifications: j['notifications'] as bool? ?? false,
    paused: j['paused'] as bool? ?? false,
    language: j['language'] as String? ?? 'en',
    clinicianInstructions: j['clinicianInstructions'] as String? ?? '',
    medicationTimes: (j['medicationTimes'] as List? ?? []).cast<int>(),
  );
  CarePreferences change(Map<String, dynamic> values) =>
      CarePreferences.fromJson({...toJson(), ...values});
}

@immutable
class RoutineEvent {
  const RoutineEvent({
    required this.id,
    required this.at,
    required this.kind,
    this.completedAt,
    this.skipped = false,
    this.instructions = '',
  });
  final String id, instructions;
  final DateTime at;
  final CareKind kind;
  final DateTime? completedAt;
  final bool skipped;
  RoutineEvent complete(DateTime now, {bool skipped = false}) => RoutineEvent(
    id: id,
    at: at,
    kind: kind,
    completedAt: now,
    skipped: skipped,
    instructions: instructions,
  );
  RoutineEvent move(DateTime time) =>
      RoutineEvent(id: id, at: time, kind: kind, instructions: instructions);
  Map<String, dynamic> toJson() => {
    'id': id,
    'at': at.toUtc().toIso8601String(),
    'kind': kind.name,
    'completedAt': completedAt?.toUtc().toIso8601String(),
    'skipped': skipped,
    'instructions': instructions,
  };
  factory RoutineEvent.fromJson(Map<String, dynamic> j) => RoutineEvent(
    id: j['id'] as String,
    at: DateTime.parse(j['at'] as String),
    kind: CareKind.values.byName(j['kind'] as String),
    completedAt: j['completedAt'] == null
        ? null
        : DateTime.parse(j['completedAt'] as String),
    skipped: j['skipped'] as bool? ?? false,
    instructions: j['instructions'] as String? ?? '',
  );
}

@immutable
class CareData {
  CareData({
    CarePreferences? preferences,
    this.entries = const [],
    this.events = const [],
    this.breaks = const [],
    this.consent = false,
    this.initialized = false,
    this.zoneName = '',
  }) : preferences = preferences ?? CarePreferences();
  final CarePreferences preferences;
  final List<SymptomEntry> entries;
  final List<RoutineEvent> events;
  final List<DateTime> breaks;
  final bool consent, initialized;
  final String zoneName;
  CareData copyWith({
    CarePreferences? preferences,
    List<SymptomEntry>? entries,
    List<RoutineEvent>? events,
    List<DateTime>? breaks,
    bool? consent,
    bool? initialized,
    String? zoneName,
  }) => CareData(
    preferences: preferences ?? this.preferences,
    entries: entries ?? this.entries,
    events: events ?? this.events,
    breaks: breaks ?? this.breaks,
    consent: consent ?? this.consent,
    initialized: initialized ?? this.initialized,
    zoneName: zoneName ?? this.zoneName,
  );
  Map<String, dynamic> toJson() => {
    'version': 1,
    'preferences':
        (consent
                ? preferences
                : preferences.change({
                    'clinicianInstructions': '',
                    'medicationTimes': [],
                  }))
            .toJson(),
    'entries': consent ? entries.map((v) => v.toJson()).toList() : [],
    'events': events
        .where((e) => consent || e.kind != CareKind.medication)
        .map((v) => v.toJson())
        .toList(),
    'breaks': breaks.map((v) => v.toUtc().toIso8601String()).toList(),
    'consent': consent,
    'initialized': initialized,
    'zoneName': zoneName,
  };
  factory CareData.fromJson(Map<String, dynamic> j) {
    if (j['version'] != 1) {
      throw const FormatException('Unsupported care version');
    }
    return CareData(
      preferences: CarePreferences.fromJson(
        j['preferences'] as Map<String, dynamic>,
      ),
      entries: (j['entries'] as List)
          .map((v) => SymptomEntry.fromJson(v as Map<String, dynamic>))
          .toList(),
      events: (j['events'] as List)
          .map((v) => RoutineEvent.fromJson(v as Map<String, dynamic>))
          .toList(),
      breaks: (j['breaks'] as List)
          .map((v) => DateTime.parse(v as String))
          .toList(),
      consent: j['consent'] as bool,
      initialized: j['initialized'] as bool? ?? true,
      zoneName: j['zoneName'] as String? ?? '',
    );
  }
}

abstract interface class CareRepository {
  Future<CareData> load();
  Future<void> save(CareData data);
  Future<void> delete();
}
