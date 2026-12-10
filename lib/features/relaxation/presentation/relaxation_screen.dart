import '../../../core/l10n/strings.dart';
import '../../care/presentation/care_cubit.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/widgets/page_body.dart';

class RelaxationScreen extends StatefulWidget {
  const RelaxationScreen({super.key, this.eventId});
  final String? eventId;
  @override
  State<RelaxationScreen> createState() => _RelaxationScreenState();
}

class _RelaxationScreenState extends State<RelaxationScreen>
    with WidgetsBindingObserver {
  Timer? timer;
  int remaining = 20;
  bool running = false, finished = false, saved = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed && running) stop();
  }

  void stop() {
    timer?.cancel();
    setState(() {
      running = false;
      remaining = 20;
    });
  }

  void start() {
    setState(() {
      running = true;
      finished = false;
      remaining = 20;
      saved = false;
    });
    final end = DateTime.now().add(const Duration(seconds: 20));
    timer = Timer.periodic(const Duration(milliseconds: 200), (_) {
      final seconds = (end.difference(DateTime.now()).inMilliseconds / 1000)
          .ceil()
          .clamp(0, 20);
      setState(() => remaining = seconds);
      if (seconds == 0) {
        timer?.cancel();
        HapticFeedback.mediumImpact();
        SystemSound.play(SystemSoundType.alert);
        setState(() {
          running = false;
          finished = true;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const LText('Distance viewing')),
    body: SafeArea(
      child: PageBody(
        children: [
          const SizedBox(height: 24),
          const Icon(Icons.landscape_outlined, size: 80),
          const SizedBox(height: 24),
          LText(
            finished
                ? 'A little pause, well taken.'
                : 'Look away. Let yourself rest.',
            style: Theme.of(context).textTheme.headlineLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          const LText(
            'Look at a comfortable distant object, approximately 6 meters away. You do not need to watch this screen. A gentle cue will mark the end; sound and vibration depend on device settings.',
          ),
          const SizedBox(height: 32),
          Center(
            child: LText(
              '$remaining seconds',
              style: Theme.of(context).textTheme.headlineLarge,
            ),
          ),
          const SizedBox(height: 32),
          if (!finished)
            FilledButton(
              onPressed: running ? stop : start,
              child: LText(
                running ? 'Stop immediately' : 'Start 20-second break',
              ),
            ),
          if (finished)
            BlocBuilder<CareCubit, CareState>(
              builder: (context, state) => Column(
                children: [
                  if (state.error != null) LText(state.error!),
                  FilledButton(
                    onPressed: saved || state.loading
                        ? null
                        : () async {
                            final ok = await context
                                .read<CareCubit>()
                                .recordBreak(eventId: widget.eventId);
                            if (mounted && ok) setState(() => saved = true);
                          },
                    child: LText(
                      saved ? 'Completion saved' : 'Record completed break',
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 24),
          const LText(
            'Stop if you feel discomfort. Leaving the app cancels an active timer. This is a foreground comfort timer, not a background reminder.',
          ),
          const SizedBox(height: 16),
          const LText(comfortDisclaimer),
        ],
      ),
    ),
  );
}
