import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:eye_training/features/onboarding/data/profile_repository.dart';
import 'package:eye_training/features/onboarding/domain/profile.dart';
import 'package:eye_training/features/onboarding/presentation/profile_cubit.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late SecureProfileRepository repository;
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    repository = SecureProfileRepository(const FlutterSecureStorage());
  });
  test('secure repository round trip and deletion', () async {
    expect((await repository.load()).completed, isFalse);
    await repository.save(
      const Profile(completed: true, healthConsent: true, concern: 'Dry eyes'),
    );
    expect((await repository.load()).concern, 'Dry eyes');
    await repository.delete();
    expect((await repository.load()).concern, isNull);
  });
  test(
    'corrupt stored JSON fails instead of silently resetting user data',
    () async {
      FlutterSecureStorage.setMockInitialValues({
        SecureProfileRepository.key: '{broken',
      });
      await expectLater(repository.load(), throwsFormatException);
    },
  );
  test('serialization never persists health answers without consent', () async {
    await repository.save(const Profile(concern: 'Dry eyes', surgery: 'Yes'));
    final raw = await const FlutterSecureStorage().read(
      key: SecureProfileRepository.key,
    );
    final json = jsonDecode(raw!) as Map<String, dynamic>;
    expect(json['concern'], isNull);
    expect(json['surgery'], isNull);
  });
  blocTest<ProfileCubit, ProfileState>(
    'load emits loading followed by ready profile',
    build: () => ProfileCubit(repository),
    act: (cubit) => cubit.load(),
    expect: () => [
      isA<ProfileState>().having((s) => s.loading, 'loading', true),
      isA<ProfileState>()
          .having((s) => s.loading, 'loading', false)
          .having((s) => s.error, 'error', null),
    ],
  );
}
