import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest.dart' as zones;
import 'package:timezone/timezone.dart' as tz;
import 'package:eye_training/features/care/domain/care_models.dart';
import 'package:eye_training/features/reports/data/doctor_report.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(zones.initializeTimeZones);
  for (final language in ['en', 'hy', 'ru']) {
    test(
      'multipage $language report with unicode, notes, charts and medication logs',
      () async {
        final data = CareData(
          consent: true,
          preferences: CarePreferences(
            language: language,
            clinicianInstructions:
                'User entered clinician instructions. Հայերեն. Русский.',
            medicationTimes: [600],
          ),
          entries: [
            for (var i = 1; i <= 31; i++)
              SymptomEntry(
                day: '2026-10-${i.toString().padLeft(2, '0')}',
                recordedAt: DateTime.utc(2026, 10, i),
                dryness: i % 11,
                blur: i % 5,
                fatigue: (i + 3) % 11,
                headache: i % 3,
                eye: 'both',
                screenHours: 8,
                notes: i == 31
                    ? ('Հայերեն նշումներ. Русские заметки. ' * 45)
                    : 'User entered notes.',
              ),
          ],
          events: [
            RoutineEvent(
              id: 'med1',
              at: DateTime.utc(2026, 10, 5, 10),
              kind: CareKind.medication,
              completedAt: DateTime.utc(2026, 10, 5, 10, 5),
              instructions: 'Original instructions',
            ),
          ],
          breaks: [DateTime.utc(2026, 10, 5, 11)],
        );
        final bytes = await DoctorReport().build(
          data: data,
          start: DateTime.utc(2026, 10, 1),
          end: DateTime.utc(2026, 10, 31),
          zone: tz.UTC,
          now: DateTime.utc(2026, 11, 5),
          notes:
              'Self-reported questions for my ophthalmologist. Հայերեն. Русский.',
        );
        expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
        expect(bytes.length, greaterThan(10000));
        if (Platform.environment['EYECARE_REPORT_PREVIEW'] == '1') {
          await File('/tmp/eyecare-report-$language.pdf').writeAsBytes(bytes);
        }
      },
    );
  }
  test('empty report is valid and invalid period rejected', () async {
    final report = DoctorReport();
    final bytes = await report.build(
      data: CareData(),
      start: DateTime.utc(2026, 11, 1),
      end: DateTime.utc(2026, 11, 5),
      zone: tz.UTC,
      now: DateTime.utc(2026, 11, 5),
    );
    expect(bytes, isNotEmpty);
    await expectLater(
      report.build(
        data: CareData(),
        start: DateTime.utc(2026, 11, 5),
        end: DateTime.utc(2026, 11, 1),
        zone: tz.UTC,
        now: DateTime.utc(2026, 11, 5),
      ),
      throwsArgumentError,
    );
  });
}
