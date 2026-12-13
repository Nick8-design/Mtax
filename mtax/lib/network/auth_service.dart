import 'package:dio/dio.dart';
import '../data/model/user.dart';
import 'api_client.dart';

class AuthResponse {
  final User user;
  final String token;

  const AuthResponse({required this.user, required this.token});
}

class AuthService {
  final ApiClient apiClient;

  AuthService({ApiClient? client}) : apiClient = client ?? ApiClient();

  Future<AuthResponse> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    try {
      final payload = {
        'full_name': fullName,
        'fullName': fullName,
        'email': email.trim(),
        'password': password,
      };

      Response response;
      try {
        response = await apiClient.dio.post('/auth/register', data: payload);
      } catch (e) {
        response = await apiClient.dio.post('/register', data: payload);
      }

      final data = response.data as Map<String, dynamic>;
      final token = (data['token'] ?? data['accessToken'] ?? '').toString();
      final userJson = (data['user'] ?? data['data'] ?? data) as Map<String, dynamic>;
      final user = User.fromJson(userJson);

      return AuthResponse(user: user, token: token);
    } on DioException catch (e) {
      if (e.error is ApiException) throw e.error as ApiException;
      rethrow;
    }
  }

  Future<AuthResponse> login({
    required String email,
    required String password,
  }) async {
    try {
      final payload = {
        'email': email.trim(),
        'password': password,
      };

      Response response;
      try {
        response = await apiClient.dio.post('/auth/login', data: payload);
      } catch (e) {
        response = await apiClient.dio.post('/login', data: payload);
      }

      final data = response.data as Map<String, dynamic>;
      final token = (data['token'] ?? data['accessToken'] ?? '').toString();
      final userJson = (data['user'] ?? data['data'] ?? data) as Map<String, dynamic>;
      final user = User.fromJson(userJson);

      return AuthResponse(user: user, token: token);
    } on DioException catch (e) {
      if (e.error is ApiException) throw e.error as ApiException;
      rethrow;
    }
  }

  Future<User> getMe() async {
    try {
      Response response;
      try {
        response = await apiClient.dio.get('/auth/me');
      } catch (e) {
        response = await apiClient.dio.get('/me');
      }

      final data = response.data as Map<String, dynamic>;
      final userJson = (data['user'] ?? data['data'] ?? data) as Map<String, dynamic>;
      return User.fromJson(userJson);
    } on DioException catch (e) {
      if (e.error is ApiException) throw e.error as ApiException;
      rethrow;
    }
  }
}
