import 'support/care_fakes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:eye_training/app.dart';
import 'package:eye_training/features/onboarding/domain/profile.dart';
import 'package:eye_training/features/onboarding/presentation/profile_cubit.dart';

class MemoryRepository implements ProfileRepository {
  Profile value = const Profile();
  bool fail = false;
  @override
  Future<Profile> load() async => value;
  @override
  Future<void> save(Profile profile) async {
    if (fail) throw Exception('Storage unavailable');
    value = profile;
  }

  @override
  Future<void> delete() async {
    if (fail) throw Exception('Storage unavailable');
    value = const Profile();
  }
}

void main() {
  test('consent withdrawal clears health answers', () {
    final profile = const Profile(
      healthConsent: true,
      concern: 'Dry eyes',
      surgery: 'Yes',
      blurryVision: 'Yes',
      diagnosis: 'Yes',
    ).copyWith(healthConsent: false);
    expect(profile.concern, isNull);
    expect(profile.surgery, isNull);
    expect(profile.blurryVision, isNull);
    expect(profile.diagnosis, isNull);
  });
  test('failed save preserves profile', () async {
    final repository = MemoryRepository();
    final cubit = ProfileCubit(repository);
    await cubit.load();
    repository.fail = true;
    expect(await cubit.save(const Profile(completed: true)), isFalse);
    expect(cubit.state.profile.completed, isFalse);
    expect(cubit.state.error, isNotNull);
    await cubit.close();
  });
  test('profile persists across Cubits and deletion resets storage', () async {
    final repository = MemoryRepository();
    final first = ProfileCubit(repository);
    await first.load();
    await first.save(const Profile(completed: true, name: 'Alex', sessions: 2));
    final second = ProfileCubit(repository);
    await second.load();
    expect(second.state.profile.name, 'Alex');
    expect(second.state.profile.sessions, 2);
    await second.delete();
    expect(repository.value.completed, isFalse);
    await first.close();
    await second.close();
  });
  testWidgets(
    'onboarding reaches personalized dashboard without health consent',
    (tester) async {
      final cubit = ProfileCubit(MemoryRepository());
      await cubit.load();
      await tester.pumpWidget(
        EyeCareApp(cubit: cubit, careCubit: await testCare()),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), 'Alex');
      for (var i = 0; i < 2; i++) {
        await tester.scrollUntilVisible(
          find.text('Continue'),
          150,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();
      }
      await tester.scrollUntilVisible(
        find.text('Begin my routine'),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('Begin my routine'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Begin my routine'));
      await tester.pumpAndSettle();
      expect(find.text('Hello, Alex.'), findsOneWidget);
      expect(cubit.state.profile.healthConsent, isFalse);
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      expect(find.text('Settings & privacy'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await cubit.close();
    },
  );
  testWidgets('small screen with enlarged text renders without exceptions', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final repository = MemoryRepository()
      ..value = const Profile(completed: true);
    final cubit = ProfileCubit(repository);
    await cubit.load();
    await tester.pumpWidget(
      EyeCareApp(cubit: cubit, careCubit: await testCare()),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await cubit.close();
  });
  testWidgets('stopped break is not counted', (tester) async {
    final repository = MemoryRepository()
      ..value = const Profile(completed: true);
    final cubit = ProfileCubit(repository);
    await cubit.load();
    await tester.pumpWidget(
      EyeCareApp(cubit: cubit, careCubit: await testCare()),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start a gentle break'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Start 20-second break'));
    await tester.tap(find.text('Start 20-second break'));
    await tester.pump(const Duration(seconds: 3));
    await tester.tap(find.text('Stop immediately'));
    await tester.pumpAndSettle();
    expect(cubit.state.profile.sessions, 0);
    expect(find.text('20 seconds'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await cubit.close();
  });
}
