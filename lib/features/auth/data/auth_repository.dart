import 'package:dd_doctors_app/core/api_client.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(ref.watch(apiClientProvider));
});

final apiClientProvider = Provider<ApiClient>((ref) => ApiClient());

final authControllerProvider = AsyncNotifierProvider<AuthController, AuthState>(
  AuthController.new,
);

class AuthState {
  const AuthState({this.token, this.user});

  final String? token;
  final AppUser? user;

  bool get isAuthenticated => token != null && token!.isNotEmpty;

  AuthState copyWith({String? token, AppUser? user, bool clear = false}) {
    if (clear) return const AuthState();
    return AuthState(token: token ?? this.token, user: user ?? this.user);
  }
}

class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.avatar,
  });

  final String id;
  final String name;
  final String email;
  final String phone;
  final String avatar;

  factory AppUser.fromJson(Map<String, dynamic> json) {
    return AppUser(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      email: json['email'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      avatar: json['avatar'] as String? ?? '',
    );
  }
}

class AuthRepository {
  AuthRepository(this._client);

  static const _tokenKey = 'auth_token';
  static const _userNameKey = 'auth_user_name';
  static const _userEmailKey = 'auth_user_email';

  final ApiClient _client;
  String? _token;
  AppUser? _user;

  String? get token => _token;
  AppUser? get user => _user;

  Future<AuthState> restoreSession() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_tokenKey);
    if (token == null || token.isEmpty) {
      return const AuthState();
    }
    _token = token;
    _user = AppUser(
      id: '',
      name: prefs.getString(_userNameKey) ?? 'Пользователь',
      email: prefs.getString(_userEmailKey) ?? 'test@example.com',
      phone: '',
      avatar: '',
    );
    return AuthState(token: _token, user: _user);
  }

  Future<AuthState> login({
    required String email,
    required String password,
  }) async {
    final response = await _client.post<Map<String, dynamic>>(
      '/api/auth/login',
      data: {'email': email, 'password': password},
    );
    final token = response.data?['token'] as String? ?? '';
    final userJson =
        response.data?['user'] as Map<String, dynamic>? ?? const {};
    final user = AppUser.fromJson(userJson);
    _token = token;
    _user = user;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
    await prefs.setString(_userNameKey, user.name);
    await prefs.setString(_userEmailKey, user.email);

    return AuthState(token: token, user: user);
  }

  Future<void> logout() async {
    _token = null;
    _user = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_userNameKey);
    await prefs.remove(_userEmailKey);
  }
}

class AuthController extends AsyncNotifier<AuthState> {
  @override
  Future<AuthState> build() {
    return ref.watch(authRepositoryProvider).restoreSession();
  }

  Future<void> login({required String email, required String password}) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref
          .read(authRepositoryProvider)
          .login(email: email, password: password),
    );
  }

  Future<void> logout() async {
    await ref.read(authRepositoryProvider).logout();
    state = const AsyncData(AuthState());
  }
}
