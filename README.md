# EyeCare AI 2.0 — Smart Personalized Daily Care

An extension of the existing Flutter app. Existing onboarding, profile data, themes, navigation and guided breaks are preserved.

## Run

Validated SDK: Flutter 3.44.8 stable / Dart 3.12.2. Commit `pubspec.lock` for reproducible resolution.

```sh
flutter pub get
flutter analyze
flutter test
flutter run
```

Supported mobile targets: iOS 15+ and Android API 23+. iOS requires Xcode, a simulator runtime and CocoaPods. Runner Keychain entitlements are included. Use normal simulator signing (`flutter build ios --simulator --debug`) for runtime storage checks: an unsigned `--no-codesign` build can compile but fail Keychain access. Keep the existing bundle ID and signing team to preserve saved Keychain access.

Android requires the Android SDK and access to Google Maven/Maven Central on the first build. Notification permission, scheduled/boot receivers and Java desugaring are configured. Third-party plugins currently emit Gradle/Kotlin deprecation warnings.

No backend, API keys or environment secrets are needed. No code generation is required.

## Implemented

- **Personalized routines:** deterministic schedules from screen time, daytime/overnight work hours, working days, quiet hours, preferences and recent self-reported dryness/fatigue. Distance viewing, optional blinking/rest and daily check-ins remain non-clinical wellness activities.
- **Daily check-ins:** all four 0–10 scores, affected eye, estimated screen hours and notes; date selection, secure offline persistence, editing, confirmed deletion and history. Missing days stay blank.
- **Smart reminders:** native Android/iOS opt-in scheduling, intervals, work/quiet hours, pause, in-app snooze, cancellation/rescheduling, timezone/DST handling and generic lock-screen text. Medication times/instructions must be explicitly entered; no dosing is generated.
- **Progress:** rolling 7/30-day charts for symptoms, daily completed breaks and routine adherence; recorded-day averages, empty states, numeric and screen-reader values.
- **Doctor reports:** period selection, self-reported symptoms/notes, medication taken/skipped logs with instruction snapshots, routine/activity counts and dryness/fatigue charts. Embedded Unicode fonts work offline. Native PDF preview supports print/share.
- **Localization and privacy:** Armenian, English and Russian; light/dark/system themes; separate tracking consent, consent withdrawal and full local deletion with notification cancellation.

The old `eyecare.profile.v1` schema and all-time session count are preserved. New timestamped care history uses `eyecare.care.v1`. Legacy sessions are excluded from dated analytics because no dates were previously recorded.

## Reminder limits

Up to 60 upcoming alerts are queued and refilled on startup/resume and care changes. Daily care shows the queue count and coverage time. Frequent schedules may cover less than a day; open the app regularly. Travel-timezone changes while the app is closed are reconciled at the next open.

Android inexact alarms may be delayed or batched. Permissions, Focus and power policies can suppress alerts. Quiet hours apply to medication alerts too. This is not a time-critical medication alerting system. Snooze is available in Daily care, not as a lock-screen action. One daytime/overnight shift is supported; split shifts are not.

## Privacy and storage

All profile and care history stays in platform secure storage. New symptoms/medication instructions require explicit consent. Withdrawal erases that health history; full deletion also removes wellness activity, preferences and the profile and cancels alerts. Read/write failures surface errors without silently replacing records. Android backup is disabled. Uninstalling alone may not erase iOS Keychain data.

Exported PDFs contain sensitive data and become separate copies outside app deletion control. No cloud sync, AI transmission, telemetry or diagnosis is performed. The versioned secure JSON repository is suitable for this local MVP; large multi-year datasets should migrate to an encrypted transactional database.

## Verification

Automated tests cover legacy compatibility, repository/Cubit behavior, CRUD, consent, failures, deterministic rules, quiet/overnight work hours, DST, timezone changes, snooze, permission denial, deduplication and queue caps, notification method-channel contracts, multilingual PDF generation, localized large-text light/dark layouts, touch targets and chart semantics.

Generate synthetic PDF/UI preview fixtures under `/tmp` with:

```sh
EYECARE_REPORT_PREVIEW=1 flutter test
```

Native physical-device timed notification delivery and external print/share destinations still require acceptance testing. Mocks do not prove hardware-backed encryption. See the implementation document for exact decisions and limits.

## Medical scope

Routines support comfort and healthy habits. They do not treat or cure pseudomyopia, reverse myopia, estimate refractive error or restore vision. Symptom changes do not prove a cure or causation. Sudden vision loss, severe eye pain, new flashes or a curtain over vision require urgent professional eye care. Follow your clinician's own instructions.

[Implementation details and changed files](docs/EYECARE_2_IMPLEMENTATION.md)

### Results from this implementation

- `flutter analyze`: no issues found.
- `flutter test`: all 51 tests passed.
- `flutter build apk --debug`: successful; APK at `build/app/outputs/flutter-apk/app-debug.apk`. Third-party deprecation/toolchain warnings remain.
- `flutter build ios --simulator --debug`: successful; signed build installed and opened the existing dashboard on iPhone 17 with saved profile data.
- Synthetic English/Armenian/Russian PDF generation passed; rendered pages were inspected for Unicode and pagination.
- Physical-device notification delivery, battery restrictions, native printing and external sharing were not verified.
# eye_training
