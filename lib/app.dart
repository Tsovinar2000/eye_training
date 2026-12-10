import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'features/care/presentation/care_cubit.dart';
import 'features/care/presentation/care_screens.dart';
import 'features/care/presentation/report_screen.dart';
import 'features/reminders/data/reminder_service.dart';
import 'core/theme/app_theme.dart';
import 'features/onboarding/presentation/onboarding_screen.dart';
import 'features/onboarding/presentation/profile_cubit.dart';
import 'features/dashboard/presentation/dashboard_screen.dart';
import 'features/settings/presentation/settings_screen.dart';
import 'features/relaxation/presentation/relaxation_screen.dart';

class EyeCareApp extends StatefulWidget {
  const EyeCareApp({super.key, required this.cubit, required this.careCubit});
  final ProfileCubit cubit;
  final CareCubit careCubit;
  @override
  State<EyeCareApp> createState() => _EyeCareAppState();
}

class _EyeCareAppState extends State<EyeCareApp> with WidgetsBindingObserver {
  late final GoRouter router;
  final refresh = RouterRefresh();
  late final StreamSubscription<ProfileState> subscription;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    var completed = widget.cubit.state.profile.completed;
    subscription = widget.cubit.stream.listen((state) {
      if (!completed && state.profile.completed) {
        widget.careCubit.savePreferences(
          widget.careCubit.state.data.preferences.change({
            'screenHours': state.profile.screenHours,
            'interval': state.profile.breakMinutes,
          }),
        );
      }
      completed = state.profile.completed;
      refresh.refresh();
    });
    router = GoRouter(
      refreshListenable: refresh,
      initialLocation: '/',
      redirect: (context, state) {
        if (!widget.cubit.state.profile.completed &&
            state.uri.path != '/onboarding') {
          return '/onboarding';
        }
        if (widget.cubit.state.profile.completed &&
            state.uri.path == '/onboarding') {
          return '/';
        }
        return null;
      },
      routes: [
        GoRoute(path: '/', builder: (_, _) => const DashboardScreen()),
        GoRoute(
          path: '/onboarding',
          builder: (_, _) => const OnboardingScreen(),
        ),
        GoRoute(path: '/settings', builder: (_, _) => const SettingsScreen()),
        GoRoute(
          path: '/relax',
          builder: (_, state) =>
              RelaxationScreen(eventId: state.uri.queryParameters['event']),
        ),
        GoRoute(
          path: '/checkin',
          builder: (_, state) =>
              CheckInScreen(day: state.uri.queryParameters['day']),
        ),
        GoRoute(path: '/routine', builder: (_, _) => const RoutineScreen()),
        GoRoute(
          path: '/routine/preferences',
          builder: (_, _) => const RoutinePreferencesScreen(),
        ),
        GoRoute(path: '/progress', builder: (_, _) => const ProgressScreen()),
        GoRoute(path: '/report', builder: (_, _) => const ReportScreen()),
      ],
    );
    final service = widget.careCubit.reminders;
    if (service is LocalReminderService) {
      service.onTap = () => router.go('/routine');
      if (service.launchRequested) {
        service.launchRequested = false;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) router.go('/routine');
        });
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) widget.careCubit.refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    final service = widget.careCubit.reminders;
    if (service is LocalReminderService) service.onTap = null;
    subscription.cancel();
    router.dispose();
    refresh.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider.value(value: widget.cubit),
      BlocProvider.value(value: widget.careCubit),
    ],
    child: BlocBuilder<ProfileCubit, ProfileState>(
      builder: (context, state) => BlocBuilder<CareCubit, CareState>(
        builder: (context, care) => MaterialApp.router(
          title: 'EyeCare AI',
          locale: Locale(care.data.preferences.language),
          supportedLocales: const [Locale('en'), Locale('hy'), Locale('ru')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.build(Brightness.light),
          darkTheme: AppTheme.build(Brightness.dark),
          themeMode: switch (state.profile.theme) {
            'light' => ThemeMode.light,
            'dark' => ThemeMode.dark,
            _ => ThemeMode.system,
          },
          routerConfig: router,
        ),
      ),
    ),
  );
}

class RouterRefresh extends ChangeNotifier {
  void refresh() => notifyListeners();
}
