import 'dart:convert';

import 'package:dd_doctors_app/features/doctors/data/doctor_models.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

final localDoctorStoreProvider = Provider<LocalDoctorStore>((ref) {
  return LocalDoctorStore();
});

final favoriteIdsProvider =
    AsyncNotifierProvider<FavoriteIdsController, Set<String>>(
      FavoriteIdsController.new,
    );

final appointmentRecordsProvider =
    AsyncNotifierProvider<
      AppointmentRecordsController,
      List<AppointmentRecord>
    >(AppointmentRecordsController.new);

class LocalDoctorStore {
  static const _favoriteIdsKey = 'favorite_doctor_ids';
  static const _appointmentsKey = 'appointment_records';
  static const _doctorsCacheKey = 'cached_doctors_page';
  static const _specialtiesCacheKey = 'cached_specialties';

  Future<Set<String>> loadFavoriteIds() async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getStringList(_favoriteIdsKey) ?? const []).toSet();
  }

  Future<void> saveFavoriteIds(Set<String> ids) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_favoriteIdsKey, ids.toList()..sort());
  }

  Future<List<AppointmentRecord>> loadAppointments() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_appointmentsKey) ?? const [];
    return raw
        .map((item) => jsonDecode(item) as Map<String, dynamic>)
        .map(AppointmentRecord.fromJson)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  Future<void> saveAppointments(List<AppointmentRecord> appointments) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      _appointmentsKey,
      appointments.map((item) => jsonEncode(item.toJson())).toList(),
    );
  }

  Future<void> cacheDoctorsPage(DoctorsPage page) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _doctorsCacheKey,
      jsonEncode({
        'doctors': page.doctors.map((doctor) => doctor.toJson()).toList(),
        'pagination': {
          'page': page.pagination.page,
          'total': page.pagination.total,
          'pages': page.pagination.pages,
          'hasNext': page.pagination.hasNext,
        },
      }),
    );
  }

  Future<DoctorsPage?> loadCachedDoctorsPage() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_doctorsCacheKey);
    if (raw == null) return null;
    return DoctorsPage.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  Future<void> cacheSpecialties(List<Specialty> specialties) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _specialtiesCacheKey,
      jsonEncode(specialties.map((item) => item.toJson()).toList()),
    );
  }

  Future<List<Specialty>?> loadCachedSpecialties() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_specialtiesCacheKey);
    if (raw == null) return null;
    return (jsonDecode(raw) as List<dynamic>)
        .whereType<Map<String, dynamic>>()
        .map(Specialty.fromJson)
        .toList();
  }
}

class FavoriteIdsController extends AsyncNotifier<Set<String>> {
  @override
  Future<Set<String>> build() {
    return ref.watch(localDoctorStoreProvider).loadFavoriteIds();
  }

  Future<void> toggle(String doctorId) async {
    final current = {...state.value ?? <String>{}};
    if (current.contains(doctorId)) {
      current.remove(doctorId);
    } else {
      current.add(doctorId);
    }
    state = AsyncData(current);
    await ref.read(localDoctorStoreProvider).saveFavoriteIds(current);
  }
}

class AppointmentRecordsController
    extends AsyncNotifier<List<AppointmentRecord>> {
  @override
  Future<List<AppointmentRecord>> build() {
    return ref.watch(localDoctorStoreProvider).loadAppointments();
  }

  Future<void> add(AppointmentRecord appointment) async {
    final next = [appointment, ...state.value ?? const <AppointmentRecord>[]];
    state = AsyncData(next);
    await ref.read(localDoctorStoreProvider).saveAppointments(next);
  }
}
