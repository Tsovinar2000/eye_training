import '../../../core/l10n/strings.dart';
import '../../care/presentation/care_cubit.dart';
import '../../care/presentation/care_screens.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/widgets/page_body.dart';
import '../../onboarding/presentation/profile_cubit.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});
  @override
  Widget build(BuildContext context) => BlocBuilder<ProfileCubit, ProfileState>(
    builder: (context, state) {
      final cubit = context.read<ProfileCubit>();
      return Scaffold(
        appBar: AppBar(title: const LText('Settings & privacy')),
        body: SafeArea(
          child: PageBody(
            children: [
              LText(
                'Make it yours',
                style: Theme.of(context).textTheme.headlineLarge,
              ),
              const SizedBox(height: 24),
              DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: state.profile.theme,
                decoration: InputDecoration(
                  labelText: tr(context, 'Appearance'),
                ),
                items: const [
                  DropdownMenuItem(
                    value: 'system',
                    child: LText('Follow device'),
                  ),
                  DropdownMenuItem(value: 'light', child: LText('Light')),
                  DropdownMenuItem(value: 'dark', child: LText('Dark')),
                ],
                onChanged: state.loading
                    ? null
                    : (v) => cubit.save(state.profile.copyWith(theme: v)),
              ),
              const SizedBox(height: 24),
              BlocBuilder<CareCubit, CareState>(
                builder: (context, care) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      key: ValueKey(care.data.preferences.language),
                      initialValue: care.data.preferences.language,
                      decoration: InputDecoration(labelText: 'Language'),
                      items: const [
                        DropdownMenuItem(value: 'en', child: LText('English')),
                        DropdownMenuItem(value: 'hy', child: LText('Հայերեն')),
                        DropdownMenuItem(value: 'ru', child: LText('Русский')),
                      ],
                      onChanged: care.loading
                          ? null
                          : (v) => context.read<CareCubit>().savePreferences(
                              care.data.preferences.change({'language': v}),
                            ),
                    ),
                    TextButton(
                      onPressed: () => context.push('/routine/preferences'),
                      child: const LText('Routine preferences'),
                    ),
                    if (care.data.consent)
                      TextButton(
                        onPressed: () async {
                          final c = context.read<CareCubit>();
                          if (await confirmDelete(
                            context,
                            'Withdraw tracking consent and erase health history',
                          )) {
                            await c.consent(false);
                          }
                        },
                        child: const LText(
                          'Withdraw tracking consent and erase health history',
                        ),
                      ),
                    if (care.error != null) LText(care.error!),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const LText('Store optional health answers'),
                subtitle: const LText(
                  'Turning this off deletes the saved health answers.',
                ),
                value: state.profile.healthConsent,
                onChanged: state.loading
                    ? null
                    : (v) =>
                          cubit.save(state.profile.copyWith(healthConsent: v)),
              ),
              const SizedBox(height: 16),
              const WellnessCard(
                child: LText(
                  'Your data stays on this device in platform secure storage. There is no cloud sync, analytics tracking, or AI transmission in this version. Data is retained until you delete it. Device backup behavior depends on your platform settings.',
                ),
              ),
              const SizedBox(height: 24),
              const LText(
                'Medical information',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const LText(comfortDisclaimer),
              const SizedBox(height: 16),
              const LText(urgentGuidance),
              const SizedBox(height: 24),
              if (state.error != null)
                LText(
                  state.error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              OutlinedButton.icon(
                icon: const Icon(Icons.delete_outline),
                label: const LText('Delete all app data'),
                onPressed: state.loading
                    ? null
                    : () async {
                        final confirmed = await showDialog<bool>(
                          context: context,
                          builder: (context) => AlertDialog(
                            title: const LText('Delete your data?'),
                            content: const LText(
                              'Your profile, care history, preferences and session count will be permanently removed and notifications canceled. You will return to onboarding.',
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(context, false),
                                child: const LText('Cancel'),
                              ),
                              FilledButton(
                                onPressed: () => Navigator.pop(context, true),
                                child: const LText('Delete'),
                              ),
                            ],
                          ),
                        );
                        if (confirmed == true && context.mounted) {
                          final deleted = await context
                              .read<CareCubit>()
                              .deleteAll();
                          if (deleted) await cubit.delete();
                        }
                      },
              ),
            ],
          ),
        ),
      );
    },
  );
}
