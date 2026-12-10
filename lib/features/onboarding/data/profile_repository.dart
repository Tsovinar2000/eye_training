import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../domain/profile.dart';

class SecureProfileRepository implements ProfileRepository {
  SecureProfileRepository(this.storage);
  final FlutterSecureStorage storage;
  static const key = 'eyecare.profile.v1';
  @override
  Future<Profile> load() async {
    final value = await storage.read(key: key);
    return value == null
        ? const Profile()
        : Profile.fromJson(jsonDecode(value) as Map<String, dynamic>);
  }

  @override
  Future<void> save(Profile profile) =>
      storage.write(key: key, value: jsonEncode(profile.toJson()));
  @override
  Future<void> delete() => storage.delete(key: key);
}
