# EyeCare AI 2.0 implementation

## Audit and preserved behavior

The starting app used flutter_bloc/Cubit, go_router, Flutter Secure Storage and Material 3. It contained onboarding, a personalized dashboard, a foreground distance-viewing timer, privacy/deletion settings, a versioned profile and ten automated tests. There was no backend, AI client, history database, reminder adapter, chart package, localization framework or report generator.

The implementation preserves the project and native app identifiers, the profile key (`eyecare.profile.v1`), profile JSON fields, theme/navigation conventions and existing foreground timer behavior. Legacy all-time sessions remain visible. They have no timestamps and are intentionally excluded from new dated analytics.

## Added files and responsibilities

- `lib/features/care/domain/care_models.dart`: validated daily symptoms, preferences, routine events, stored completion times, medication instruction snapshots and a versioned care snapshot.
- `lib/features/care/domain/routine_engine.dart`: deterministic timezone-aware scheduling and period summaries.
- `lib/features/care/data/care_repository.dart`: secure offline persistence under `eyecare.care.v1`, separate from the legacy profile.
- `lib/features/care/presentation/care_cubit.dart`: serialized mutations, consent, scheduling reconciliation, completion, snooze and deletion.
- `lib/features/care/presentation/care_screens.dart`: daily check-in/edit/history, routine/preferences and rolling 7/30-day progress.
- `lib/features/care/presentation/report_screen.dart`: period selection, physician notes and PDF preview/print/share.
- `lib/features/reminders/data/reminder_service.dart`: injectable native reminder port and Android/iOS adapter.
- `lib/features/reports/data/doctor_report.dart`: offline A4 PDF with subjective symptoms, notes, medication adherence and dated dryness/fatigue charts.
- `lib/core/l10n/strings.dart`: English/Armenian/Russian app strings, including existing screens and safety copy. Flutter localization delegates handle native date/time controls.
- `assets/fonts`: SIL Open Font License Noto Sans and Noto Sans Armenian fonts embedded in reports, avoiding network font retrieval.

Existing app/main/dashboard/onboarding/timer/settings/theme files were extended rather than replaced. Android adds permission declarations, boot receivers and Java desugaring. iOS adds notification delegation and Keychain entitlements. The app bundle identifier is unchanged.

## Rules engine

Inputs are working days, work hours, screen hours, preferred interval, optional blink/rest/check-in flags, quiet hours and the latest check-in dated within seven days. Missing symptom history uses the user's baseline preferences. No condition is inferred.

Within the screen-time portion of a workday, distance tasks use the chosen interval. Blinking replaces every third break when enabled. If recent self-reported dryness or fatigue is at least 6/10, wellness intervals longer than 20 minutes are capped at 20 minutes and blinking replaces every second task. This is a transparent comfort heuristic, not clinical treatment. Optional rest occurs at the end of the screen window and check-in near workday end. The engine never interprets clinician instructions or changes a medication dose.

Medication tasks require non-empty explicit instructions and user-entered times. They run on all days at those times, independently of workdays, subject to quiet hours. Past medication logs retain the exact instructions from when the event was planned. The app does not automatically generate medication times, and quiet-hour suppression is disclosed in preferences.

Quiet hours can cross midnight; equal start/end disables quiet hours. Work hours represent one daytime or overnight work window. Selected workdays are shift-start dates; early-morning tasks belong to the preceding start day. Split shifts are not implemented. Explicit workday selection supports weekends. A snooze starts ten minutes from now and advances to the next permitted minute if needed. Only one pending task with a given stable day/minute/kind ID is retained.

Dates use local calendar components. Nonexistent spring-forward wall times are skipped. Repeated fall-back wall times produce one event per ID. The current IANA timezone is read on startup/resume, and a timezone change regenerates future tasks. Completed/past tasks retain their recorded instants. UTC/GMT aliases have an explicit fallback.

## Persistence, consent and errors

All care data stays local in platform secure storage. New symptom and medication collection requires a separate explicit local-tracking consent. The legacy onboarding health-answer consent retains its original meaning. Withdrawal of tracking consent deletes symptoms, clinician instructions and medication tasks/logs. Routine/break activity is separate wellness history; full app deletion removes that too, cancels notifications and deletes the old profile.

One daily check-in is stored per local calendar date. Saving an existing date edits that record; history supports direct editing and confirmed deletion. Missing days have no synthetic symptom records and do not lower averages. Records include a UTC update timestamp and the selected local day. Writes complete before success is reported. Write failures preserve previous data and permit retry. Corrupt startup data blocks mutations until successfully loaded, rather than being silently replaced.

The care repository is one secure JSON snapshot, consistent with the app's existing storage. It is appropriate for this local MVP; large multi-year histories should migrate to an encrypted transactional database with versioned migrations. No existing data is silently deleted to bound storage. There is no cloud sync, backend transmission, AI call or account integration.

## Notifications and platform limits

Notifications are disabled by default. Saving enabled preferences requests system permission. Denial leaves the entire routine usable and shows the status; a previous denial may require system settings. Scheduling cancels the app's previous queue before installing up to 60 future tasks (below iOS's pending-alert limit). Completion, snooze, settings changes, pause, consent withdrawal and deletion reconcile/cancel the queue. The routine screen shows the queued count and coverage time.

The queue is refilled on app startup/resume and user mutations. It is finite, not a promise of indefinite scheduling while the app is never reopened. Frequent schedules can exhaust 60 alerts within a day. Travel-timezone changes while the app remains closed are not reconciled until the next open. Android uses inexact alarms and can delay or batch delivery in power-saving modes. iOS Focus and either platform's settings can suppress alerts. Do not use this app for time-critical medication delivery. These constraints are shown to users; no exact-alarm permissions or background Dart timer promises are used.

Tapping an alert opens Daily care. Snooze is provided in that screen, including for expired tasks; there is no lock-screen quick-action implementation. Lock-screen text is generic and does not disclose symptoms or medication instructions. Android restores installed scheduled alerts after boot through the plugin's receiver.

## Analytics and reports

Rolling weekly/monthly views show all four symptom scores, daily completed breaks and routine adherence. Charts include dated screen-reader values, numeric values and missing-data markers, with theme-derived contrast. Adherence is completed due wellness tasks / recorded due wellness tasks for the selected period; medication adherence is kept separate. Tasks are not reconstructed for dates before tracking began. An unrelated completed break counts as activity, not automatic completion of all reminders.

PDF export supports up to a year selected within the date picker and embeds Unicode fonts. The report labels subjective inputs as self-reported, includes exact user notes, local dates/timezone, completed breaks, routine counts, medication taken/skipped logs with planned and recorded times, and dryness/fatigue bars. Only logged symptom dates appear in report charts; missing days are not rendered as zero. No diagnosis, causal conclusion, refractive estimate or cure metric is generated. Native preview/printing/sharing is user initiated. Exported copies contain sensitive data and are outside the app's deletion control.

## Verification

See README for current command results. Test suites cover legacy storage compatibility, care round trips, corruption/failure recovery, CRUD and consent, deterministic schedules, DST gaps/overlaps, quiet/workday boundaries, deduplication, snooze, permission denial, timezone changes, queue caps, platform-channel notification contracts, PDF generation in three languages, localized light/dark large-text rendering, labeled touch targets and chart semantics.

Hardware-backed Keychain/Keystore behavior is not proved by mocks. Signed simulator startup was tested separately. Actual timed background notification delivery, physical-device battery restrictions, native printing and external share destinations still require device acceptance testing. There is no code generation step because models and localization are explicitly typed source files without generator dependencies.

### Native integration finding

An unsigned simulator build reached the secure-storage retry screen. Runner Keychain entitlements were added and a normally signed simulator build was installed. It opened the existing dashboard with the previously saved profile. Use normal signing for Keychain runtime checks; compilation alone is insufficient. Existing profile identifiers were retained.

Final automated suite: 51 passing tests and no Flutter analyzer issues. Android debug assembly succeeded after Maven dependencies downloaded. Third-party Gradle/Kotlin/Java deprecation and SDK-tool metadata warnings remain; they are not app analyzer findings.
