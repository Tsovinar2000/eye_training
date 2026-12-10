import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../domain/care_models.dart';

class SecureCareRepository implements CareRepository {
  const SecureCareRepository(this.storage);
  final FlutterSecureStorage storage;
  static const key = 'eyecare.care.v1';
  @override
  Future<CareData> load() async {
    final raw = await storage.read(key: key);
    return raw == null
        ? CareData()
        : CareData.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  @override
  Future<void> save(CareData data) =>
      storage.write(key: key, value: jsonEncode(data.toJson()));
  @override
  Future<void> delete() => storage.delete(key: key);
}
