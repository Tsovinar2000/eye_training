import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:eye_training/features/care/data/care_repository.dart';
import 'package:eye_training/features/care/domain/care_models.dart';
import 'package:eye_training/features/onboarding/data/profile_repository.dart';
import 'package:eye_training/features/onboarding/domain/profile.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));
  test(
    'care data round trip does not modify existing profile storage',
    () async {
      const storage = FlutterSecureStorage();
      final profiles = SecureProfileRepository(storage);
      const care = SecureCareRepository(storage);
      await profiles.save(
        const Profile(
          completed: true,
          name: 'Alex',
          sessions: 12,
          breakMinutes: 30,
        ),
      );
      final before = await storage.read(key: SecureProfileRepository.key);
      await care.save(
        CareData(
          consent: true,
          entries: [
            SymptomEntry(
              day: '2026-11-05',
              recordedAt: DateTime.utc(2026, 11, 5),
              dryness: 3,
              blur: 2,
              fatigue: 5,
              headache: 0,
              eye: 'left',
              screenHours: 7,
              notes: 'Հայերեն Русский',
            ),
          ],
          preferences: CarePreferences(language: 'hy'),
        ),
      );
      final restored = await care.load();
      expect(restored.entries.single.notes, 'Հայերեն Русский');
      expect(restored.preferences.language, 'hy');
      expect(await storage.read(key: SecureProfileRepository.key), before);
      await care.delete();
      expect((await profiles.load()).sessions, 12);
    },
  );
  test('malformed JSON and unsupported versions fail visibly', () async {
    const storage = FlutterSecureStorage();
    const care = SecureCareRepository(storage);
    for (final value in ['bad', '{"version":999}']) {
      await storage.write(key: SecureCareRepository.key, value: value);
      await expectLater(care.load(), throwsFormatException);
    }
  });
  test('serialization redacts health data without tracking consent', () async {
    const care = SecureCareRepository(FlutterSecureStorage());
    await care.save(
      CareData(
        preferences: CarePreferences(
          clinicianInstructions: 'Private',
          medicationTimes: [600],
        ),
        entries: [
          SymptomEntry(
            day: '2026-11-05',
            recordedAt: DateTime.utc(2026, 11, 5),
            dryness: 5,
            blur: 2,
            fatigue: 3,
            headache: 0,
            eye: 'both',
            screenHours: 6,
          ),
        ],
        events: [
          RoutineEvent(
            id: 'private',
            at: DateTime.utc(2026, 11, 5, 10),
            kind: CareKind.medication,
            instructions: 'Private',
          ),
        ],
      ),
    );
    final restored = await care.load();
    expect(restored.entries, isEmpty);
    expect(restored.events, isEmpty);
    expect(restored.preferences.clinicianInstructions, isEmpty);
    expect(restored.preferences.medicationTimes, isEmpty);
  });
  test('legacy profile fields remain compatible', () {
    final profile = Profile.fromJson({
      'completed': true,
      'name': 'Existing',
      'sessions': 8,
      'screenHours': 9,
      'breakMinutes': 45,
    });
    expect(profile.completed, isTrue);
    expect(profile.sessions, 8);
    expect(profile.screenHours, 9);
    expect(profile.breakMinutes, 45);
  });
}
