import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:timezone/timezone.dart' as tz;
import '../../../core/l10n/strings.dart';
import '../../../core/widgets/page_body.dart';
import '../domain/care_models.dart';
import '../domain/routine_engine.dart';
import 'care_cubit.dart';

String kindLabel(CareKind kind) => switch (kind) {
  CareKind.distance => 'Distance viewing',
  CareKind.blink => 'Gentle blinking',
  CareKind.relax => 'Optional relaxation',
  CareKind.checkIn => 'Symptom check-in',
  CareKind.medication => 'Your medication instructions',
};
String timeLabel(BuildContext context, int minute) =>
    TimeOfDay(hour: (minute % 1440) ~/ 60, minute: minute % 60).format(context);

class CarePage extends StatelessWidget {
  const CarePage({super.key, required this.title, required this.builder});
  final String title;
  final List<Widget> Function(BuildContext, CareState) builder;
  @override
  Widget build(BuildContext context) => BlocBuilder<CareCubit, CareState>(
    builder: (context, state) => Scaffold(
      appBar: AppBar(title: LText(title)),
      body: SafeArea(
        child: state.loading
            ? const Center(child: CircularProgressIndicator())
            : PageBody(
                children: [
                  if (state.error != null) ...[
                    LText(
                      state.error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                    FilledButton(
                      onPressed: () => context.read<CareCubit>().load(),
                      child: const LText('Retry'),
                    ),
                  ],
                  if (state.error == null) ...builder(context, state),
                ],
              ),
      ),
    ),
  );
}

class TrackingConsent extends StatelessWidget {
  const TrackingConsent({super.key});
  @override
  Widget build(BuildContext context) => WellnessCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LText(
          'Allow local health tracking',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 16),
        const LText(
          'Your symptom records, notes and medication instructions stay in secure storage on this device. Nothing is sent to AI or a server. You can withdraw consent and erase this health history.',
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: () => context.read<CareCubit>().consent(true),
          child: const LText('I agree to local health tracking'),
        ),
      ],
    ),
  );
}

class CheckInScreen extends StatefulWidget {
  const CheckInScreen({super.key, this.day});
  final String? day;
  @override
  State<CheckInScreen> createState() => _CheckInScreenState();
}

class _CheckInScreenState extends State<CheckInScreen> {
  DateTime? date;
  bool initialized = false;
  int dryness = 0, blur = 0, fatigue = 0, headache = 0;
  double screenHours = 6;
  String eye = 'both';
  final notes = TextEditingController();
  @override
  void dispose() {
    notes.dispose();
    super.dispose();
  }

  void select(DateTime value, CareData data) {
    date = value;
    final matching = data.entries.where((e) => e.day == dayKey(value)).toList();
    final entry = matching.isEmpty ? null : matching.first;
    dryness = entry?.dryness ?? 0;
    blur = entry?.blur ?? 0;
    fatigue = entry?.fatigue ?? 0;
    headache = entry?.headache ?? 0;
    screenHours = entry?.screenHours ?? data.preferences.screenHours.toDouble();
    eye = entry?.eye ?? 'both';
    notes.text = entry?.notes ?? '';
  }

  @override
  Widget build(BuildContext context) => CarePage(
    title: 'Daily check-in',
    builder: (context, state) {
      final cubit = context.read<CareCubit>();
      final today = tz.TZDateTime.from(cubit.clock(), cubit.zone);
      if (!state.data.consent) return [const TrackingConsent()];
      if (!initialized) {
        select(
          widget.day == null
              ? DateTime(today.year, today.month, today.day)
              : DateTime.parse(widget.day!),
          state.data,
        );
        initialized = true;
      }
      final history = [...state.data.entries]
        ..sort((a, b) => b.day.compareTo(a.day));
      return [
        const LText('Self-reported symptoms, not a diagnosis.'),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          icon: const Icon(Icons.calendar_today_outlined),
          label: Text(
            DateFormat.yMMMd(
              Localizations.localeOf(context).languageCode,
            ).format(date!),
          ),
          onPressed: () async {
            final picked = await showDatePicker(
              context: context,
              initialDate: date!,
              firstDate: DateTime(2020),
              lastDate: DateTime(today.year, today.month, today.day),
            );
            if (picked != null && mounted) {
              setState(() => select(picked, state.data));
            }
          },
        ),
        score('Dryness', dryness, (v) => dryness = v),
        score('Blurry distance vision', blur, (v) => blur = v),
        score('Eye fatigue', fatigue, (v) => fatigue = v),
        score('Headache', headache, (v) => headache = v),
        DropdownButtonFormField<String>(
          isExpanded: true,
          key: ValueKey('${dayKey(date!)}:$eye'),
          initialValue: eye,
          decoration: InputDecoration(
            labelText:
                '${tr(context, 'Left eye')} / ${tr(context, 'Right eye')} / ${tr(context, 'Both eyes')}',
          ),
          items: [
            for (final pair in [
              ('left', 'Left eye'),
              ('right', 'Right eye'),
              ('both', 'Both eyes'),
            ])
              DropdownMenuItem(
                value: pair.$1,
                child: LText(
                  pair.$2,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
          onChanged: (v) => setState(() => eye = v!),
        ),
        const SizedBox(height: 16),
        LText('Estimated screen hours'),
        Text(screenHours.toStringAsFixed(1)),
        Slider(
          value: screenHours,
          min: 0,
          max: 24,
          divisions: 48,
          label: screenHours.toStringAsFixed(1),
          semanticFormatterCallback: (v) =>
              '${tr(context, 'Estimated screen hours')}: $v',
          onChanged: (v) => setState(() => screenHours = v),
        ),
        TextField(
          controller: notes,
          maxLength: 2000,
          maxLines: 3,
          decoration: InputDecoration(
            labelText: tr(context, 'Notes (optional)'),
          ),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          icon: const Icon(Icons.check),
          label: const LText('Save'),
          onPressed: () async {
            final ok = await cubit.saveEntry(
              SymptomEntry(
                day: dayKey(date!),
                recordedAt: cubit.clock(),
                dryness: dryness,
                blur: blur,
                fatigue: fatigue,
                headache: headache,
                eye: eye,
                screenHours: screenHours,
                notes: notes.text.trim(),
              ),
            );
            if (ok && context.mounted) {
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(SnackBar(content: LText('Done')));
            }
          },
        ),
        const SizedBox(height: 24),
        LText('History', style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 12),
        if (history.isEmpty)
          const LText(
            'No check-ins yet. Missing days are not treated as zero symptoms.',
          ),
        for (final entry in history)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: WellnessCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    DateFormat.yMMMd(
                      Localizations.localeOf(context).languageCode,
                    ).format(DateTime.parse(entry.day)),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  Text(
                    '${tr(context, 'Dryness')}: ${entry.dryness}/10 · ${tr(context, 'Eye fatigue')}: ${entry.fatigue}/10',
                  ),
                  if (entry.notes.isNotEmpty) Text(entry.notes),
                  Wrap(
                    spacing: 12,
                    children: [
                      TextButton.icon(
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: () => setState(
                          () => select(DateTime.parse(entry.day), state.data),
                        ),
                        label: const LText('Edit'),
                      ),
                      TextButton.icon(
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () async {
                          final yes = await confirmDelete(
                            context,
                            'Delete this check-in?',
                          );
                          if (yes) {
                            await cubit.deleteEntry(entry.day);
                          }
                        },
                        label: const LText('Delete'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 16),
        const LText(urgentGuidance),
      ];
    },
  );
  Widget score(String label, int value, ValueChanged<int> update) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const SizedBox(height: 16),
      Text(
        '${tr(context, label)}: $value/10',
        style: Theme.of(context).textTheme.titleMedium,
      ),
      Slider(
        value: value.toDouble(),
        min: 0,
        max: 10,
        divisions: 10,
        label: '$value/10',
        semanticFormatterCallback: (v) =>
            '${tr(context, label)}: ${v.round()}/10',
        onChanged: (v) => setState(() => update(v.round())),
      ),
    ],
  );
}

Future<bool> confirmDelete(BuildContext context, String title) async =>
    await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: LText(title),
        content: const LText('This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const LText('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const LText('Delete'),
          ),
        ],
      ),
    ) ??
    false;

class RoutineScreen extends StatelessWidget {
  const RoutineScreen({super.key});
  @override
  Widget build(BuildContext context) => CarePage(
    title: 'Daily care',
    builder: (context, state) {
      final cubit = context.read<CareCubit>();
      final today = dayKey(tz.TZDateTime.from(cubit.clock(), cubit.zone));
      final events = state.data.events
          .where((e) => dayKey(tz.TZDateTime.from(e.at, cubit.zone)) == today)
          .toList();
      return [
        const LText(
          'General wellness suggestions. The schedule does not treat or cure pseudomyopia.',
        ),
        const LText(
          'Recent dryness or fatigue of 6/10 or more uses a 20-minute comfort interval when your preference is longer. Blinking and relaxation remain optional. Follow your clinician’s activity instructions.',
        ),
        const SizedBox(height: 16),
        FilledButton.tonalIcon(
          onPressed: () => context.push('/routine/preferences'),
          icon: const Icon(Icons.tune),
          label: const LText('Routine preferences'),
        ),
        const SizedBox(height: 16),
        if (state.reminderError != null) ...[
          LText(state.reminderError!),
          TextButton(
            onPressed: () => cubit.refresh(),
            child: const LText('Retry'),
          ),
        ],
        LText(
          state.permission
              ? 'Permission granted'
              : 'Permission not granted. Enable notifications in system settings if previously denied.',
        ),
        Text(
          '${cubit.zone.name} · ${tr(context, 'Scheduled reminders')}: ${state.scheduled}',
        ),
        if (state.coverage != null)
          Text(
            '${tr(context, 'Scheduled through')}: ${DateFormat.yMMMd(Localizations.localeOf(context).languageCode).add_Hm().format(tz.TZDateTime.from(state.coverage!, cubit.zone))}',
          ),
        const SizedBox(height: 8),
        const LText(
          'Offline reminders are queued up to the next 60 tasks. Open the app regularly to refill. Android may delay delivery; system settings can suppress alerts.',
        ),
        const SizedBox(height: 24),
        if (events.isEmpty)
          const LText(
            'No tasks today. Adjust your workdays, screen time or quiet hours.',
          ),
        for (final e in events)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: WellnessCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${DateFormat.Hm().format(tz.TZDateTime.from(e.at, cubit.zone))} · ${tr(context, kindLabel(e.kind))}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  if (e.kind == CareKind.medication) Text(e.instructions),
                  if (e.completedAt != null)
                    LText(
                      e.kind == CareKind.medication
                          ? (e.skipped
                                ? 'Skipped (self-reported)'
                                : 'Taken (self-reported)')
                          : 'Done',
                    ),
                  if (e.completedAt == null)
                    Wrap(
                      spacing: 8,
                      children: [
                        TextButton(
                          onPressed: () => e.kind == CareKind.checkIn
                              ? context.push('/checkin')
                              : e.kind == CareKind.distance ||
                                    e.kind == CareKind.relax
                              ? context.push(
                                  '/relax?event=${Uri.encodeComponent(e.id)}',
                                )
                              : cubit.complete(e.id),
                          child: LText(
                            e.kind == CareKind.medication
                                ? 'Taken (self-reported)'
                                : e.kind == CareKind.checkIn
                                ? 'Daily check-in'
                                : e.kind == CareKind.distance ||
                                      e.kind == CareKind.relax
                                ? 'Start a gentle break'
                                : 'Done',
                          ),
                        ),
                        if (e.kind == CareKind.medication)
                          TextButton(
                            onPressed: () =>
                                cubit.complete(e.id, skipped: true),
                            child: const LText('Skipped (self-reported)'),
                          ),
                        TextButton(
                          onPressed: () => cubit.snooze(e.id),
                          child: const LText('Snooze 10 minutes'),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
      ];
    },
  );
}

class RoutinePreferencesScreen extends StatefulWidget {
  const RoutinePreferencesScreen({super.key});
  @override
  State<RoutinePreferencesScreen> createState() =>
      _RoutinePreferencesScreenState();
}

class _RoutinePreferencesScreenState extends State<RoutinePreferencesScreen> {
  CarePreferences? draft;
  final instructions = TextEditingController();
  String? error;
  @override
  void dispose() {
    instructions.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CarePage(
    title: 'Routine preferences',
    builder: (context, state) {
      if (draft == null) {
        draft = state.data.preferences;
        instructions.text = draft!.clinicianInstructions;
      }
      final p = draft!;
      return [
        const LText(
          'General wellness suggestions. The schedule does not treat or cure pseudomyopia.',
        ),
        const SizedBox(height: 16),
        for (final field in [
          ('Work start', 'workStart', p.workStart),
          ('Work end', 'workEnd', p.workEnd),
          ('Quiet hours start', 'quietStart', p.quietStart),
          ('Quiet hours end', 'quietEnd', p.quietEnd),
        ])
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: LText(field.$1),
            trailing: Text(timeLabel(context, field.$3)),
            onTap: () async {
              final picked = await showTimePicker(
                context: context,
                initialTime: TimeOfDay(
                  hour: (field.$3 % 1440) ~/ 60,
                  minute: field.$3 % 60,
                ),
              );
              if (picked != null && mounted) {
                final j = {
                  ...p.toJson(),
                  field.$2: picked.hour * 60 + picked.minute,
                };
                try {
                  setState(() => draft = CarePreferences.fromJson(j));
                } catch (_) {
                  setState(
                    () => error =
                        'Work start and end must differ. Medication times require your explicit instructions.',
                  );
                }
              }
            },
          ),
        const LText(
          'Workdays refer to shift start dates. An end earlier than the start means an overnight shift.',
        ),
        const LText(
          'Equal quiet-hour times disable quiet hours. Screen hours limit the break window within your workday.',
        ),
        const SizedBox(height: 16),
        const LText('Workdays'),
        Wrap(
          spacing: 8,
          children: [
            for (var i = 1; i <= 7; i++)
              FilterChip(
                tooltip: DateFormat.EEEE(
                  Localizations.localeOf(context).languageCode,
                ).format(DateTime(2026, 11, 1 + i)),
                label: Text(
                  MaterialLocalizations.of(context).narrowWeekdays[i % 7],
                ),
                selected: p.weekdays.contains(i),
                onSelected: (v) => change({
                  'weekdays': v
                      ? [...p.weekdays, i]
                      : p.weekdays.where((d) => d != i).toList(),
                }),
              ),
          ],
        ),
        const SizedBox(height: 16),
        LText('Estimated screen hours'),
        Text('${p.screenHours}'),
        Slider(
          value: p.screenHours.toDouble(),
          min: 0,
          max: 24,
          divisions: 24,
          label: '${p.screenHours}',
          onChanged: (v) => change({'screenHours': v.round()}),
        ),
        DropdownButtonFormField<int>(
          isExpanded: true,
          initialValue: p.interval,
          decoration: InputDecoration(
            labelText: tr(context, 'Break interval (minutes)'),
          ),
          items:
              ({
                    ...{5, 10, 15, 20, 30, 45, 60, 90, 120},
                    p.interval,
                  }.toList()..sort())
                  .map((v) => DropdownMenuItem(value: v, child: Text('$v')))
                  .toList(),
          onChanged: (v) => change({'interval': v}),
        ),
        for (final flag in [
          ('Gentle blinking', 'blink', p.blink),
          ('Optional relaxation', 'relax', p.relax),
          ('Daily check-in', 'checkIn', p.checkIn),
          ('Enable notifications', 'notifications', p.notifications),
          ('Pause reminders', 'paused', p.paused),
        ])
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: LText(flag.$1),
            value: flag.$3,
            onChanged: (v) => change({flag.$2: v}),
          ),
        const SizedBox(height: 16),
        if (!state.data.consent) const TrackingConsent(),
        if (state.data.consent) ...[
          TextField(
            controller: instructions,
            maxLength: 2000,
            maxLines: 3,
            decoration: InputDecoration(
              labelText: tr(
                context,
                'Clinician or user-provided medication instructions',
              ),
            ),
          ),
          const LText(
            'No dosing or medication changes are suggested. Quiet hours also apply to medication reminders.',
          ),
          for (final minute in p.medicationTimes)
            ListTile(
              title: Text(timeLabel(context, minute)),
              trailing: IconButton(
                tooltip: tr(context, 'Delete'),
                icon: const Icon(Icons.delete_outline),
                onPressed: () => change({
                  'medicationTimes': p.medicationTimes
                      .where((m) => m != minute)
                      .toList(),
                }),
              ),
            ),
          TextButton.icon(
            icon: const Icon(Icons.add_alarm),
            label: const LText('Add explicit medication reminder time'),
            onPressed: () async {
              if (instructions.text.trim().isEmpty) {
                setState(
                  () => error =
                      'Work start and end must differ. Medication times require your explicit instructions.',
                );
                return;
              }
              final picked = await showTimePicker(
                context: context,
                initialTime: const TimeOfDay(hour: 9, minute: 0),
              );
              if (picked != null && mounted) {
                change({
                  'clinicianInstructions': instructions.text.trim(),
                  'medicationTimes': {
                    ...p.medicationTimes,
                    picked.hour * 60 + picked.minute,
                  }.toList()..sort(),
                });
              }
            },
          ),
        ],
        if (error != null)
          LText(
            error!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: () async {
            final cubit = context.read<CareCubit>();
            try {
              final prefs = p.change({
                'clinicianInstructions': state.data.consent
                    ? instructions.text.trim()
                    : '',
                'medicationTimes': state.data.consent ? p.medicationTimes : [],
              });
              final ok = await cubit.savePreferences(prefs);
              if (ok && context.mounted) context.pop();
            } catch (_) {
              if (mounted) {
                setState(
                  () => error =
                      'Work start and end must differ. Medication times require your explicit instructions.',
                );
              }
            }
          },
          child: const LText('Save'),
        ),
      ];
    },
  );
  void change(Map<String, dynamic> values) =>
      setState(() => draft = draft!.change(values));
}

class ProgressScreen extends StatefulWidget {
  const ProgressScreen({super.key});
  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  int days = 7;
  String metric = 'Dryness';
  @override
  Widget build(BuildContext context) => CarePage(
    title: 'Progress',
    builder: (context, state) {
      final cubit = context.read<CareCubit>();
      final now = tz.TZDateTime.from(cubit.clock(), cubit.zone);
      final end = tz.TZDateTime(cubit.zone, now.year, now.month, now.day);
      final start = tz.TZDateTime(
        cubit.zone,
        now.year,
        now.month,
        now.day - days + 1,
      );
      final summary = ProgressSummary(
        data: state.data,
        start: start,
        end: end,
        now: now,
        zone: cubit.zone,
      );
      return [
        SegmentedButton<int>(
          segments: const [
            ButtonSegment(value: 7, label: LText('Week')),
            ButtonSegment(value: 30, label: LText('Month')),
          ],
          selected: {days},
          onSelectionChanged: (v) => setState(() => days = v.first),
        ),
        const SizedBox(height: 24),
        WellnessCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LText('Completed breaks'),
              Text(
                '${summary.breaks}',
                style: Theme.of(context).textTheme.headlineLarge,
              ),
              const SizedBox(height: 16),
              LText('Routine adherence'),
              Text(
                summary.adherence == null
                    ? tr(context, 'No due tasks recorded')
                    : '${(summary.adherence! * 100).round()}% (${summary.completed}/${summary.planned})',
              ),
              const SizedBox(height: 12),
              Text(
                '${tr(context, 'Recorded days')}: ${summary.entries.length}/$days',
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        DropdownButtonFormField<String>(
          isExpanded: true,
          initialValue: metric,
          decoration: InputDecoration(
            labelText: tr(context, 'Self-reported symptoms, not a diagnosis.'),
          ),
          items: [
            for (final m in [
              'Dryness',
              'Eye fatigue',
              'Blurry distance vision',
              'Headache',
              'Completed breaks',
              'Routine adherence',
            ])
              DropdownMenuItem(
                value: m,
                child: LText(m, maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: (v) => setState(() => metric = v!),
        ),
        const SizedBox(height: 16),
        if (summary.entries.isEmpty &&
            metric != 'Completed breaks' &&
            metric != 'Routine adherence')
          const WellnessCard(
            child: LText(
              'No check-ins yet. Missing days are not treated as zero symptoms.',
            ),
          ),
        if (metric == 'Completed breaks' || metric == 'Routine adherence')
          ActivityChart(
            data: state.data,
            start: start,
            days: days,
            metric: metric,
            zone: cubit.zone,
            now: now,
          )
        else if (summary.entries.isNotEmpty)
          SymptomChart(
            entries: summary.entries,
            start: start,
            days: days,
            metric: metric,
          ),
        const SizedBox(height: 16),
        Text(
          '${tr(context, 'Dryness')}: ${summary.dryness?.toStringAsFixed(1) ?? '—'}/10 · ${tr(context, 'Eye fatigue')}: ${summary.fatigue?.toStringAsFixed(1) ?? '—'}/10',
        ),
        const SizedBox(height: 16),
        const LText(
          'Only tasks recorded by the app are counted. Missing days stay blank. Observed changes do not prove a cure or causation.',
        ),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: () => context.push('/report'),
          icon: const Icon(Icons.picture_as_pdf_outlined),
          label: const LText('Doctor report'),
        ),
      ];
    },
  );
}

class SymptomChart extends StatelessWidget {
  const SymptomChart({
    super.key,
    required this.entries,
    required this.start,
    required this.days,
    required this.metric,
  });
  final List<SymptomEntry> entries;
  final DateTime start;
  final int days;
  final String metric;
  @override
  Widget build(BuildContext context) {
    final map = {for (final e in entries) e.day: e};
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < days; i++)
            Builder(
              builder: (context) {
                final date = DateTime(start.year, start.month, start.day + i);
                final entry = map[dayKey(date)];
                final value = entry == null
                    ? null
                    : switch (metric) {
                        'Eye fatigue' => entry.fatigue,
                        'Blurry distance vision' => entry.blur,
                        'Headache' => entry.headache,
                        _ => entry.dryness,
                      };
                final label =
                    '${dayKey(date)}: ${tr(context, metric)} ${value == null ? tr(context, 'No data') : '$value/10'}';
                return Semantics(
                  label: label,
                  child: ExcludeSemantics(
                    child: Tooltip(
                      message: label,
                      child: SizedBox(
                        width: 52,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            SizedBox(
                              height: 130,
                              child: Align(
                                alignment: Alignment.bottomCenter,
                                child: Container(
                                  width: 24,
                                  height: value == null
                                      ? 1
                                      : (value * 10 + 2).toDouble(),
                                  decoration: BoxDecoration(
                                    color: value == null
                                        ? Theme.of(context).colorScheme.outline
                                        : Theme.of(context).colorScheme.primary,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                ),
                              ),
                            ),
                            Text(value == null ? '—' : '$value'),
                            Text(
                              '${date.day}/${date.month}',
                              style: Theme.of(context).textTheme.labelSmall,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}

class ActivityChart extends StatelessWidget {
  const ActivityChart({
    super.key,
    required this.data,
    required this.start,
    required this.days,
    required this.metric,
    required this.zone,
    required this.now,
  });
  final CareData data;
  final DateTime start, now;
  final int days;
  final String metric;
  final tz.Location zone;
  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (var i = 0; i < days; i++)
          Builder(
            builder: (context) {
              final day = tz.TZDateTime(
                zone,
                start.year,
                start.month,
                start.day + i,
              );
              final summary = ProgressSummary(
                data: data,
                start: day,
                end: day,
                now: now,
                zone: zone,
              );
              final adherence = metric == 'Routine adherence';
              final value = adherence
                  ? summary.adherence
                  : summary.breaks.toDouble();
              final label = value == null
                  ? '—'
                  : adherence
                  ? '${(value * 100).round()}%'
                  : '${value.round()}';
              final semantic = '${dayKey(day)}: ${tr(context, metric)} $label';
              return Semantics(
                label: semantic,
                child: ExcludeSemantics(
                  child: Tooltip(
                    message: semantic,
                    child: SizedBox(
                      width: 56,
                      child: Column(
                        children: [
                          SizedBox(
                            height: 120,
                            child: Align(
                              alignment: Alignment.bottomCenter,
                              child: Container(
                                width: 24,
                                height: value == null
                                    ? 1
                                    : adherence
                                    ? value * 100 + 2
                                    : (value * 8 + 2).clamp(2, 110),
                                decoration: BoxDecoration(
                                  color: value == null
                                      ? Theme.of(context).colorScheme.outline
                                      : Theme.of(context).colorScheme.primary,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                              ),
                            ),
                          ),
                          Text(label),
                          Text(
                            '${day.day}/${day.month}',
                            style: Theme.of(context).textTheme.labelSmall,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
      ],
    ),
  );
}
