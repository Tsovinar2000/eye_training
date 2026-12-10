import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../domain/profile.dart';

class ProfileState {
  const ProfileState({
    this.profile = const Profile(),
    this.loading = false,
    this.error,
  });
  final Profile profile;
  final bool loading;
  final String? error;
}

class ProfileCubit extends Cubit<ProfileState> {
  ProfileCubit(this.repository) : super(const ProfileState(loading: true));
  final ProfileRepository repository;
  Future<void> load() async {
    emit(ProfileState(profile: state.profile, loading: true));
    try {
      emit(ProfileState(profile: await repository.load()));
    } catch (error) {
      if (kDebugMode) {
        debugPrint(
          'Profile storage read failed: ${error is PlatformException ? error.code : error.runtimeType}',
        );
      }
      emit(
        ProfileState(
          profile: state.profile,
          error: 'Your saved data could not be opened. Please retry.',
        ),
      );
    }
  }

  Future<bool> save(Profile profile) async {
    if (state.loading) return false;
    final previous = state.profile;
    emit(ProfileState(profile: previous, loading: true));
    try {
      await repository.save(profile);
      emit(ProfileState(profile: profile));
      return true;
    } catch (_) {
      emit(
        ProfileState(
          profile: previous,
          error: 'Could not save your changes. Please try again.',
        ),
      );
      return false;
    }
  }

  Future<void> delete() async {
    if (state.loading) return;
    final previous = state.profile;
    emit(ProfileState(profile: previous, loading: true));
    try {
      await repository.delete();
      emit(const ProfileState());
    } catch (_) {
      emit(
        ProfileState(
          profile: previous,
          error: 'Could not delete your data. Please retry.',
        ),
      );
    }
  }
}
