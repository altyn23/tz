import 'package:dd_doctors_app/core/app_error.dart';
import 'package:dd_doctors_app/core/api_client.dart';
import 'package:dd_doctors_app/features/auth/data/auth_repository.dart';
import 'package:dd_doctors_app/features/doctors/data/doctor_models.dart';
import 'package:dd_doctors_app/features/doctors/data/local_doctor_store.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

final doctorRepositoryProvider = Provider<DoctorRepository>((ref) {
  return DoctorRepository(
    ref.watch(apiClientProvider),
    ref.watch(authRepositoryProvider),
    ref.watch(localDoctorStoreProvider),
  );
});

final doctorQueryProvider = StateProvider<DoctorQuery>((ref) {
  return const DoctorQuery();
});

final doctorsPageProvider = FutureProvider.autoDispose<DoctorsPage>((ref) {
  final query = ref.watch(doctorQueryProvider);
  return ref.watch(doctorRepositoryProvider).fetchDoctors(query);
});

final specialtiesProvider = FutureProvider.autoDispose<List<Specialty>>((ref) {
  return ref.watch(doctorRepositoryProvider).fetchSpecialties();
});

final allDoctorsProvider = FutureProvider.autoDispose<List<Doctor>>((ref) {
  return ref.watch(doctorRepositoryProvider).fetchAllDoctors();
});

final doctorDetailProvider = FutureProvider.autoDispose.family<Doctor, String>((
  ref,
  id,
) {
  return ref.watch(doctorRepositoryProvider).fetchDoctor(id);
});

final doctorScheduleProvider = FutureProvider.autoDispose
    .family<List<Slot>, String>((ref, id) {
      return ref.watch(doctorRepositoryProvider).fetchSchedule(id);
    });

final doctorReviewsProvider = FutureProvider.autoDispose
    .family<ReviewsPage, String>((ref, id) {
      return ref.watch(doctorRepositoryProvider).fetchReviews(id);
    });

class DoctorRepository {
  DoctorRepository(this._client, this._authRepository, this._localStore);

  final ApiClient _client;
  final AuthRepository _authRepository;
  final LocalDoctorStore _localStore;

  Future<DoctorsPage> fetchDoctors(DoctorQuery query) async {
    try {
      final response = await _client.get<Map<String, dynamic>>(
        '/api/doctors',
        queryParameters: query.toQueryParameters(),
      );
      final page = DoctorsPage.fromJson(response.data ?? const {});
      if (query.page == 1 &&
          query.search.isEmpty &&
          query.specialtyId == null) {
        await _localStore.cacheDoctorsPage(page);
      }
      return page;
    } catch (_) {
      final cached = await _localStore.loadCachedDoctorsPage();
      if (cached != null) return cached;
      rethrow;
    }
  }

  Future<List<Doctor>> fetchAllDoctors() async {
    final firstPage = await fetchDoctors(const DoctorQuery());
    final doctors = [...firstPage.doctors];
    for (var page = 2; page <= firstPage.pagination.pages; page++) {
      final next = await fetchDoctors(const DoctorQuery().copyWith(page: page));
      doctors.addAll(next.doctors);
    }
    return doctors;
  }

  Future<List<Specialty>> fetchSpecialties() async {
    try {
      final response = await _client.get<List<dynamic>>('/api/specialties');
      final specialties = (response.data ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(Specialty.fromJson)
          .toList();
      await _localStore.cacheSpecialties(specialties);
      return specialties;
    } catch (_) {
      final cached = await _localStore.loadCachedSpecialties();
      if (cached != null) return cached;
      rethrow;
    }
  }

  Future<Doctor> fetchDoctor(String id) async {
    final response = await _client.get<Map<String, dynamic>>(
      '/api/doctors/$id',
    );
    return Doctor.fromJson(response.data ?? const {});
  }

  Future<List<Slot>> fetchSchedule(String id) async {
    final response = await _client.get<List<dynamic>>(
      '/api/doctors/$id/schedule',
    );
    return (response.data ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(Slot.fromJson)
        .toList();
  }

  Future<ReviewsPage> fetchReviews(String id) async {
    final response = await _client.get<Map<String, dynamic>>(
      '/api/doctors/$id/reviews',
    );
    return ReviewsPage.fromJson(response.data ?? const {});
  }

  Future<void> createAppointment(AppointmentFormData appointment) async {
    final token = _authRepository.token;
    if (token == null || token.isEmpty) {
      throw const AppError('Войдите в аккаунт, чтобы записаться на приём');
    }

    final file = appointment.testResultsPath == null
        ? null
        : await MultipartFile.fromFile(appointment.testResultsPath!);

    final form = FormData.fromMap({
      'scheduleSlotId': appointment.scheduleSlotId,
      'complaints': appointment.complaints,
      'height': appointment.height,
      'weight': appointment.weight,
      if (appointment.chronicDiseases?.trim().isNotEmpty ?? false)
        'chronicDiseases': appointment.chronicDiseases,
      'testResults': ?file,
    });

    final response = await _client.post<Map<String, dynamic>>(
      '/api/appointments',
      data: form,
      token: token,
    );
    if (response.statusCode != 201) {
      throw const AppError('Запись не была создана');
    }
  }
}
