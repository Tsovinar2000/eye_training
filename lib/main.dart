import 'features/care/presentation/care_cubit.dart';
import 'features/care/data/care_repository.dart';
import 'features/reminders/data/reminder_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'app.dart';
import 'features/onboarding/data/profile_repository.dart';
import 'features/onboarding/presentation/profile_cubit.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final cubit = ProfileCubit(
    SecureProfileRepository(const FlutterSecureStorage()),
  );
  await cubit.load();
  final care = CareCubit(
    const SecureCareRepository(FlutterSecureStorage()),
    LocalReminderService(),
  );
  await care.load(
    screenHours: cubit.state.profile.screenHours,
    interval: cubit.state.profile.breakMinutes,
  );
  runApp(Bootstrap(cubit: cubit, care: care));
}

class Bootstrap extends StatefulWidget {
  const Bootstrap({super.key, required this.cubit, required this.care});
  final ProfileCubit cubit;
  final CareCubit care;
  @override
  State<Bootstrap> createState() => _BootstrapState();
}

class _BootstrapState extends State<Bootstrap> {
  late bool ready;
  @override
  void initState() {
    super.initState();
    ready = widget.cubit.state.error == null;
  }

  @override
  Widget build(BuildContext context) {
    if (ready) return EyeCareApp(cubit: widget.cubit, careCubit: widget.care);
    return MaterialApp(
      home: Scaffold(
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Your saved data could not be opened. Retry to continue safely.',
                  ),
                  FilledButton(
                    onPressed: () async {
                      await widget.cubit.load();
                      if (mounted) {
                        setState(
                          () => ready = widget.cubit.state.error == null,
                        );
                      }
                    },
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
