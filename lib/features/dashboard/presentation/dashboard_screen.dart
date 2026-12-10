import '../../../core/l10n/strings.dart';
import '../../care/presentation/care_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../core/widgets/page_body.dart';
import '../../onboarding/presentation/profile_cubit.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});
  @override
  Widget build(BuildContext context) => BlocBuilder<ProfileCubit, ProfileState>(
    builder: (context, state) => BlocBuilder<CareCubit, CareState>(
      builder: (context, care) {
        final p = state.profile;
        final colors = Theme.of(context).colorScheme;
        return Scaffold(
          appBar: AppBar(
            title: const LText('EyeCare AI'),
            actions: [
              IconButton(
                tooltip: tr(context, 'Settings'),
                onPressed: () => context.push('/settings'),
                icon: const Icon(Icons.settings_outlined),
              ),
            ],
          ),
          body: SafeArea(
            child: PageBody(
              children: [
                LText(
                  'YOUR DAILY MOMENT OF CARE',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: colors.primary,
                    letterSpacing: 1.5,
                  ),
                ),
                const SizedBox(height: 12),
                LText(
                  p.name.isEmpty
                      ? 'Welcome to a calmer day.'
                      : 'Hello, ${p.name}.',
                  style: Theme.of(context).textTheme.headlineLarge,
                ),
                const SizedBox(height: 8),
                const LText('Small pauses. More comfortable screen habits.'),
                const SizedBox(height: 28),
                WellnessCard(
                  color: colors.primaryContainer,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.landscape_outlined, size: 40),
                      const SizedBox(height: 20),
                      LText(
                        'Let your eyes take a breath.',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 12),
                      LText(
                        'Your preferred rhythm: a break every ${care.data.preferences.interval} minutes. Take 20 seconds to look toward a distant object, if comfortable.',
                      ),
                      const SizedBox(height: 24),
                      FilledButton.icon(
                        onPressed: () => context.push('/relax'),
                        icon: const Icon(Icons.play_arrow_rounded),
                        label: const LText('Start a gentle break'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                LText(
                  'Your wellness routine',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 16),
                WellnessCard(
                  child: Column(
                    children: [
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.check_circle_outline),
                        title: const LText('Comfort sessions completed'),
                        subtitle: const LText('All time, on this device'),
                        trailing: LText(
                          '${p.sessions + care.data.breaks.length}',
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                      ),
                      const Divider(),
                      const ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(Icons.water_drop_outlined),
                        title: LText('A gentle reminder'),
                        subtitle: LText(
                          'Blink naturally. Follow your own clinician’s care instructions.',
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                WellnessCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      LText(
                        'Daily care',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 12),
                      if (care.loading) const LinearProgressIndicator(),
                      if (care.error != null) LText(care.error!),
                      if (care.data.entries.isEmpty)
                        const LText(
                          'No check-ins yet. Missing days are not treated as zero symptoms.',
                        ),
                      if (care.data.entries.isNotEmpty)
                        Builder(
                          builder: (context) {
                            final entries = [...care.data.entries]
                              ..sort((a, b) => b.day.compareTo(a.day));
                            final entry = entries.first;
                            return LText(
                              '${entry.day} · ${tr(context, 'Dryness')}: ${entry.dryness}/10 · ${tr(context, 'Eye fatigue')}: ${entry.fatigue}/10',
                            );
                          },
                        ),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          FilledButton.tonalIcon(
                            onPressed: () => context.push('/checkin'),
                            icon: const Icon(Icons.edit_note),
                            label: const LText('Daily check-in'),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => context.push('/routine'),
                            icon: const Icon(Icons.checklist),
                            label: const LText('Daily care'),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => context.push('/progress'),
                            icon: const Icon(Icons.bar_chart),
                            label: const LText('Progress'),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => context.push('/report'),
                            icon: const Icon(Icons.picture_as_pdf_outlined),
                            label: const LText('Doctor report'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                const LText(comfortDisclaimer),
                const SizedBox(height: 16),
                ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  title: const LText('When to seek urgent care'),
                  children: const [
                    Padding(
                      padding: EdgeInsets.all(16),
                      child: LText(urgentGuidance),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}
