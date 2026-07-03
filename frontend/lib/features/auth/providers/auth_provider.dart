import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../../../core/storage/secure_storage.dart';
import '../../../shared/models/user_model.dart';

class AuthState {
  final UserModel? user;
  final bool loading;
  final String? error;

  const AuthState({this.user, this.loading = false, this.error});
  AuthState copyWith({UserModel? user, bool? loading, String? error}) =>
      AuthState(user: user ?? this.user, loading: loading ?? this.loading, error: error);
}

class AuthNotifier extends StateNotifier<AuthState> {
  AuthNotifier() : super(const AuthState());

  Future<void> loadFromStorage() async {
    final token = await SecureStorage.getAccessToken();
    if (token == null) return;
    try {
      final res = await ApiClient.instance.get(ApiEndpoints.me);
      final user = UserModel.fromJson(res.data['data'] as Map<String, dynamic>);
      state = AuthState(user: user);
    } catch (_) {
      await SecureStorage.clear();
    }
  }

  Future<bool> login(String email, String password) async {
    state = state.copyWith(loading: true, error: null);
    try {
      final res = await ApiClient.instance.post(ApiEndpoints.login, data: {
        'email': email,
        'password': password,
      });
      final data = res.data['data'] as Map<String, dynamic>;
      await SecureStorage.setAccessToken(data['access_token'] as String);
      await SecureStorage.setRefreshToken(data['refresh_token'] as String);
      final user = UserModel.fromJson(data['user'] as Map<String, dynamic>);
      await SecureStorage.setRole(user.role);
      state = AuthState(user: user);
      return true;
    } on DioException catch (e) {
      final msg = (e.response?.data['message'] as String?) ?? 'Login failed';
      state = state.copyWith(loading: false, error: msg);
      return false;
    }
  }

  Future<bool> register(String email, String password, String fullName, String phone) async {
    state = state.copyWith(loading: true, error: null);
    try {
      final res = await ApiClient.instance.post(ApiEndpoints.register, data: {
        'email': email,
        'password': password,
        'full_name': fullName,
        'phone': phone,
      });
      final data = res.data['data'] as Map<String, dynamic>;
      await SecureStorage.setAccessToken(data['access_token'] as String);
      await SecureStorage.setRefreshToken(data['refresh_token'] as String);
      final user = UserModel.fromJson(data['user'] as Map<String, dynamic>);
      await SecureStorage.setRole(user.role);
      state = AuthState(user: user);
      return true;
    } on DioException catch (e) {
      final msg = (e.response?.data['message'] as String?) ?? 'Registration failed';
      state = state.copyWith(loading: false, error: msg);
      return false;
    }
  }

  Future<void> logout() async {
    final refresh = await SecureStorage.getRefreshToken();
    if (refresh != null) {
      try {
        await ApiClient.instance.post(ApiEndpoints.logout, data: {'refresh_token': refresh});
      } catch (_) {}
    }
    await SecureStorage.clear();
    state = const AuthState();
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>(
  (ref) => AuthNotifier(),
);
