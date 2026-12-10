import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:eye_training/core/l10n/strings.dart';
import 'package:eye_training/core/theme/app_theme.dart';
import 'package:eye_training/features/care/domain/care_models.dart';
import 'package:eye_training/features/care/presentation/care_cubit.dart';
import 'package:eye_training/features/care/presentation/care_screens.dart';
import 'support/care_fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final font = FontLoader('Roboto')
      ..addFont(rootBundle.load('assets/fonts/NotoSans-Regular.ttf'));
    await font.load();
  });
  Future<CareCubit> pumpScreen(
    WidgetTester tester,
    Widget screen, {
    String language = 'en',
    bool dark = false,
    bool consent = true,
    List<SymptomEntry> entries = const [],
  }) async {
    final care = await testCare(
      initial: CareData(
        consent: consent,
        entries: entries,
        initialized: true,
        preferences: CarePreferences(language: language),
      ),
    );
    await tester.pumpWidget(
      RepaintBoundary(
        key: const ValueKey('capture'),
        child: BlocProvider.value(
          value: care,
          child: MaterialApp(
            locale: Locale(language),
            supportedLocales: const [Locale('en'), Locale('hy'), Locale('ru')],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            theme: AppTheme.build(dark ? Brightness.dark : Brightness.light),
            home: screen,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return care;
  }

  final example = SymptomEntry(
    day: '2026-11-05',
    recordedAt: DateTime.utc(2026, 11, 5, 9),
    dryness: 4,
    blur: 2,
    fatigue: 5,
    headache: 0,
    eye: 'both',
    screenHours: 6,
    notes: 'My note',
  );
  testWidgets('check-in asks consent before displaying symptom fields', (
    tester,
  ) async {
    final care = await pumpScreen(
      tester,
      const CheckInScreen(),
      consent: false,
    );
    expect(find.byType(Slider), findsNothing);
    await tester.tap(find.text('I agree to local health tracking'));
    await tester.pumpAndSettle();
    expect(care.state.data.consent, isTrue);
    expect(find.byType(Slider), findsWidgets);
  });
  testWidgets(
    'check-in edits existing daily entry and deletes it after confirmation',
    (tester) async {
      final care = await pumpScreen(
        tester,
        const CheckInScreen(),
        entries: [example],
      );
      final slider = tester.widget<Slider>(find.byType(Slider).first);
      expect(slider.value, 4);
      slider.onChanged!(8);
      await tester.pump();
      final save = find.widgetWithText(FilledButton, 'Save');
      await tester.scrollUntilVisible(
        save,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(save);
      await tester.pumpAndSettle();
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(care.state.data.entries.single.dryness, 8);
      expect(care.state.data.entries.length, 1);
      final delete = find.widgetWithText(TextButton, 'Delete');
      await tester.scrollUntilVisible(
        delete,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(delete);
      await tester.pumpAndSettle();
      await tester.tap(delete);
      await tester.pumpAndSettle();
      expect(find.text('Delete this check-in?'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await tester.pumpAndSettle();
      expect(care.state.data.entries, isEmpty);
    },
  );
  for (final language in ['en', 'hy', 'ru']) {
    for (final dark in [false, true]) {
      testWidgets(
        '$language progress and check-in render with large text in ${dark ? 'dark' : 'light'} mode',
        (tester) async {
          tester.view.physicalSize = const Size(390, 844);
          tester.view.devicePixelRatio = 1;
          tester.platformDispatcher.textScaleFactorTestValue = 1.6;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          await pumpScreen(
            tester,
            const ProgressScreen(),
            language: language,
            dark: dark,
            entries: [example],
          );
          expect(find.text(translate(language, 'Progress')), findsOneWidget);
          expect(tester.takeException(), isNull);
          await tester.drag(find.byType(ListView), const Offset(0, -380));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          if (Platform.environment['EYECARE_REPORT_PREVIEW'] == '1' &&
              language == 'en' &&
              dark) {
            final boundary = tester.renderObject<RenderRepaintBoundary>(
              find.byKey(const ValueKey('capture')),
            );
            await tester.runAsync(() async {
              final image = await boundary.toImage(pixelRatio: 1);
              final bytes = await image.toByteData(
                format: ui.ImageByteFormat.png,
              );
              await File(
                '/tmp/eyecare-progress-dark.png',
              ).writeAsBytes(bytes!.buffer.asUint8List());
              image.dispose();
            });
          }
          await pumpScreen(
            tester,
            const CheckInScreen(),
            language: language,
            dark: dark,
            entries: [example],
          );
          expect(
            find.text(translate(language, 'Daily check-in')),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
  testWidgets(
    'routine and preferences preserve accessible controls in dark mode',
    (tester) async {
      final handle = tester.ensureSemantics();
      await pumpScreen(tester, const RoutinePreferencesScreen(), dark: true);
      expect(tester.takeException(), isNull);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      handle.dispose();
    },
  );
  testWidgets('progress chart exposes dated symptom values to screen readers', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pumpScreen(tester, const ProgressScreen(), entries: [example]);
    await tester.drag(find.byType(ListView), const Offset(0, -350));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('2026-11-05: Dryness 4/10'), findsOneWidget);
    handle.dispose();
  });
}
