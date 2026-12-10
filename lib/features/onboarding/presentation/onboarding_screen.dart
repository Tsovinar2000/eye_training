import '../../../core/l10n/strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/widgets/page_body.dart';
import '../domain/profile.dart';
import 'profile_cubit.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  int step = 0;
  Profile draft = const Profile();
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const LText('EyeCare AI'),
      actions: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: LText('${step + 1} of 3'),
        ),
      ],
    ),
    body: SafeArea(
      child: PageBody(
        key: ValueKey(step),
        children: [
          LinearProgressIndicator(
            value: (step + 1) / 3,
            borderRadius: BorderRadius.circular(8),
          ),
          const SizedBox(height: 32),
          Icon(
            step == 0
                ? Icons.spa_outlined
                : step == 1
                ? Icons.shield_outlined
                : Icons.wb_sunny_outlined,
            size: 64,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(height: 24),
          LText(
            [
              'A little care.\nA calmer day.',
              'Your privacy comes first.',
              'Make space for a break.',
            ][step],
            style: Theme.of(context).textTheme.headlineLarge,
          ),
          const SizedBox(height: 16),
          if (step == 0) ...[
            const LText(
              'Build a gentle routine for screen-heavy days. Start small, pause often, and notice how you feel.',
            ),
            const SizedBox(height: 24),
            TextFormField(
              initialValue: draft.name,
              maxLength: 40,
              decoration: InputDecoration(
                labelText: tr(context, 'What should we call you? (optional)'),
              ),
              onChanged: (v) => draft = draft.copyWith(name: v.trim()),
            ),
            const SizedBox(height: 16),
            const WellnessCard(child: LText(comfortDisclaimer)),
          ],
          if (step == 1) ...[
            const LText(
              'Optional health answers are stored on this device using secure platform storage. Nothing is sent to a server or AI provider. You can delete your data in Settings.',
            ),
            const SizedBox(height: 16),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const LText('Allow optional health answers'),
              subtitle: const LText(
                'You can continue without sharing health information.',
              ),
              value: draft.healthConsent,
              onChanged: (v) =>
                  setState(() => draft = draft.copyWith(healthConsent: v)),
            ),
            if (draft.healthConsent) ...[
              question(
                'Main concern',
                draft.concern,
                [
                  'Eye fatigue',
                  'Dry eyes',
                  'Diagnosed pseudomyopia',
                  'General wellness',
                ],
                (v) => draft = draft.copyWith(concern: v),
              ),
              question(
                'Previous laser eye surgery?',
                draft.surgery,
                ['Yes', 'No'],
                (v) => draft = draft.copyWith(surgery: v),
              ),
              question(
                'Do you experience blurry vision?',
                draft.blurryVision,
                ['Yes', 'No'],
                (v) => draft = draft.copyWith(blurryVision: v),
              ),
              question(
                'Diagnosis from an eye specialist?',
                draft.diagnosis,
                ['Yes', 'No'],
                (v) => draft = draft.copyWith(diagnosis: v),
              ),
              const LText(
                'All questions are optional. Answers are not used to diagnose a condition.',
              ),
            ],
          ],
          if (step == 2) ...[
            LText('Typical screen time: ${draft.screenHours} hours/day'),
            Slider(
              value: draft.screenHours.toDouble(),
              min: 0,
              max: 16,
              divisions: 16,
              label: '${draft.screenHours} hours',
              onChanged: (v) => setState(
                () => draft = draft.copyWith(screenHours: v.round()),
              ),
            ),
            const SizedBox(height: 16),
            LText('Preferred break interval: ${draft.breakMinutes} minutes'),
            Slider(
              value: draft.breakMinutes.toDouble(),
              min: 5,
              max: 60,
              divisions: 11,
              label: '${draft.breakMinutes} minutes',
              onChanged: (v) => setState(
                () => draft = draft.copyWith(breakMinutes: v.round()),
              ),
            ),
            const WellnessCard(
              child: LText(
                'Your schedule is saved as a preference. Enable optional reminders in Daily care. You can start a guided break from Home.',
              ),
            ),
          ],
          const SizedBox(height: 24),
          BlocBuilder<ProfileCubit, ProfileState>(
            builder: (context, state) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (state.error != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: LText(
                      state.error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                FilledButton(
                  onPressed: state.loading
                      ? null
                      : () async {
                          if (step < 2) {
                            setState(() => step++);
                          } else {
                            await context.read<ProfileCubit>().save(
                              draft.copyWith(completed: true),
                            );
                          }
                        },
                  child: LText(
                    state.loading
                        ? 'Saving…'
                        : step == 2
                        ? 'Begin my routine'
                        : 'Continue',
                  ),
                ),
                if (step > 0)
                  TextButton(
                    onPressed: state.loading
                        ? null
                        : () => setState(() => step--),
                    child: const LText('Back'),
                  ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
  Widget question(
    String label,
    String? value,
    List<String> options,
    ValueChanged<String> update,
  ) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: DropdownButtonFormField<String>(
      key: ValueKey(label),
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(labelText: tr(context, label)),
      hint: const LText('Prefer not to answer'),
      items: [
        'Prefer not to answer',
        ...options,
      ].map((v) => DropdownMenuItem(value: v, child: LText(v))).toList(),
      onChanged: (v) => setState(() => update(v!)),
    ),
  );
}
