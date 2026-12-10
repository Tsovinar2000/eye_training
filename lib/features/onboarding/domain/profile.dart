import 'package:flutter/material.dart';

@immutable
class Profile {
  const Profile({
    this.completed = false,
    this.name = '',
    this.screenHours = 6,
    this.breakMinutes = 20,
    this.healthConsent = false,
    this.concern,
    this.surgery,
    this.blurryVision,
    this.diagnosis,
    this.theme = 'system',
    this.sessions = 0,
  });
  final bool completed, healthConsent;
  final String name, theme;
  final int screenHours, breakMinutes, sessions;
  final String? concern, surgery, blurryVision, diagnosis;

  Profile copyWith({
    bool? completed,
    String? name,
    int? screenHours,
    int? breakMinutes,
    bool? healthConsent,
    String? concern,
    String? surgery,
    String? blurryVision,
    String? diagnosis,
    String? theme,
    int? sessions,
  }) {
    final consent = healthConsent ?? this.healthConsent;
    return Profile(
      completed: completed ?? this.completed,
      name: name ?? this.name,
      screenHours: screenHours ?? this.screenHours,
      breakMinutes: breakMinutes ?? this.breakMinutes,
      healthConsent: consent,
      concern: consent ? concern ?? this.concern : null,
      surgery: consent ? surgery ?? this.surgery : null,
      blurryVision: consent ? blurryVision ?? this.blurryVision : null,
      diagnosis: consent ? diagnosis ?? this.diagnosis : null,
      theme: theme ?? this.theme,
      sessions: sessions ?? this.sessions,
    );
  }

  Map<String, dynamic> toJson() => {
    'completed': completed,
    'name': name,
    'screenHours': screenHours,
    'breakMinutes': breakMinutes,
    'healthConsent': healthConsent,
    'concern': healthConsent ? concern : null,
    'surgery': healthConsent ? surgery : null,
    'blurryVision': healthConsent ? blurryVision : null,
    'diagnosis': healthConsent ? diagnosis : null,
    'theme': theme,
    'sessions': sessions,
  };
  factory Profile.fromJson(Map<String, dynamic> json) => Profile(
    completed: json['completed'] as bool? ?? false,
    name: json['name'] as String? ?? '',
    screenHours: (json['screenHours'] as int? ?? 6).clamp(0, 16),
    breakMinutes: (json['breakMinutes'] as int? ?? 20).clamp(5, 60),
    healthConsent: json['healthConsent'] as bool? ?? false,
    concern: json['healthConsent'] == true ? json['concern'] as String? : null,
    surgery: json['healthConsent'] == true ? json['surgery'] as String? : null,
    blurryVision: json['healthConsent'] == true
        ? json['blurryVision'] as String?
        : null,
    diagnosis: json['healthConsent'] == true
        ? json['diagnosis'] as String?
        : null,
    theme: json['theme'] as String? ?? 'system',
    sessions: json['sessions'] as int? ?? 0,
  );
}

abstract interface class ProfileRepository {
  Future<Profile> load();
  Future<void> save(Profile profile);
  Future<void> delete();
}
