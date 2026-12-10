import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest.dart' as data;
import 'package:timezone/timezone.dart' as tz;
import 'package:eye_training/features/care/domain/care_models.dart';
import 'package:eye_training/features/care/presentation/care_cubit.dart';
import 'package:eye_training/features/reminders/data/reminder_service.dart';

class MemoryCareRepository implements CareRepository {
  CareData value = CareData();
  bool fail = false;
  @override
  Future<CareData> load() async {
    if (fail) throw Exception('Storage');
    return value;
  }

  @override
  Future<void> save(CareData data) async {
    if (fail) throw Exception('Storage');
    value = CareData.fromJson(data.toJson());
  }

  @override
  Future<void> delete() async {
    if (fail) throw Exception('Storage');
    value = CareData();
  }
}

class FakeReminders implements ReminderService {
  FakeReminders() {
    data.initializeTimeZones();
  }
  List<RoutineEvent> queued = [];
  bool granted = true, fail = false;
  String zoneName = 'UTC';
  int permissionRequests = 0;
  @override
  Future<tz.Location> location() async =>
      zoneName == 'UTC' ? tz.UTC : tz.getLocation(zoneName);
  @override
  Future<bool> permission({bool request = false}) async {
    if (request) permissionRequests++;
    return granted;
  }

  @override
  Future<void> replace(List<RoutineEvent> events, String language) async {
    if (fail) throw Exception('Native failure');
    queued = [...events];
  }

  @override
  Future<void> cancel() async {
    if (fail) throw Exception('Native failure');
    queued = [];
  }
}

Future<CareCubit> testCare({
  CareData? initial,
  FakeReminders? reminders,
  DateTime Function()? clock,
}) async {
  final repo = MemoryCareRepository();
  if (initial != null) repo.value = initial;
  final cubit = CareCubit(
    repo,
    reminders ?? FakeReminders(),
    clock: clock ?? () => DateTime.utc(2026, 11, 5, 10),
  );
  await cubit.load();
  addTearDown(cubit.close);
  return cubit;
}
