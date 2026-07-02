import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dd_doctors_app/core/app_error.dart';
import 'package:dio/dio.dart';

class ApiClient {
  ApiClient()
    : _dio = Dio(
        BaseOptions(
          baseUrl: 'https://dd-tz-frontend.vercel.app',
          connectTimeout: const Duration(seconds: 12),
          receiveTimeout: const Duration(seconds: 12),
        ),
      );

  final Dio _dio;

  Future<Response<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    String? token,
  }) {
    return _request(
      () => _dio.get<T>(
        path,
        queryParameters: queryParameters,
        options: _authOptions(token),
      ),
    );
  }

  Future<Response<T>> post<T>(String path, {Object? data, String? token}) {
    return _request(
      () => _dio.post<T>(path, data: data, options: _authOptions(token)),
    );
  }

  Future<Response<T>> _request<T>(Future<Response<T>> Function() run) async {
    final connectivity = await Connectivity().checkConnectivity();
    if (connectivity.contains(ConnectivityResult.none)) {
      throw const AppError('Нет подключения к интернету');
    }

    try {
      return await run();
    } on DioException catch (error) {
      final data = error.response?.data;
      if (data is Map && data['message'] is String) {
        throw AppError(data['message'] as String);
      }
      if (error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.receiveTimeout) {
        throw const AppError('Сервер не отвечает. Попробуйте позже');
      }
      throw const AppError('Не удалось загрузить данные');
    }
  }

  Options? _authOptions(String? token) {
    if (token == null || token.isEmpty) return null;
    return Options(headers: {'Authorization': 'Bearer $token'});
  }
}
