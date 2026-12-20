import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ironcraft/core/l10n/app_strings.dart';
import 'package:ironcraft/core/network/api_exception.dart';
import 'package:ironcraft/core/network/dio_client.dart';
import 'package:ironcraft/features/auth/auth_models.dart';

class AuthRepository {
  AuthRepository(this._dio);

  final Dio _dio;

  Future<AuthResult> register({
    required String email,
    required String password,
    String? fullName,
    String role = 'user',
  }) async {
    return _guard(() async {
      final response = await _dio.post<Map<String, dynamic>>(
        '/api/v1/auth/register',
        data: {
          'email': email.trim(),
          'password': password,
          if (fullName != null && fullName.trim().isNotEmpty)
            'full_name': fullName.trim(),
          'role': role,
        },
      );
      return AuthResult.fromJson(
        response.data!['data'] as Map<String, dynamic>,
      );
    });
  }

  Future<AuthResult> login({
    required String email,
    required String password,
  }) async {
    return _guard(() async {
      final response = await _dio.post<Map<String, dynamic>>(
        '/api/v1/auth/login',
        data: {
          'email': email.trim(),
          'password': password,
        },
      );
      return AuthResult.fromJson(
        response.data!['data'] as Map<String, dynamic>,
      );
    });
  }

  Future<AuthUser> me() async {
    return _guard(() async {
      final response = await _dio.get<Map<String, dynamic>>('/api/v1/auth/me');
      return AuthUser.fromJson(
        response.data!['data'] as Map<String, dynamic>,
      );
    });
  }

  Future<String?> requestPasswordReset({required String email}) async {
    return _guard(() async {
      final response = await _dio.post<Map<String, dynamic>>(
        '/api/v1/auth/forgot-password',
        data: {'email': email.trim()},
      );
      final meta = response.data?['meta'] as Map<String, dynamic>?;
      return meta?['dev_reset_url'] as String?;
    });
  }

  Future<void> resetPassword({
    required String token,
    required String newPassword,
  }) async {
    return _guard(() async {
      await _dio.post<Map<String, dynamic>>(
        '/api/v1/auth/reset-password',
        data: {
          'token': token,
          'new_password': newPassword,
        },
      );
    });
  }

  Future<AuthUser> updateProfile({
    String? fullName,
    String? email,
  }) async {
    return _guard(() async {
      final response = await _dio.patch<Map<String, dynamic>>(
        '/api/v1/users/me',
        data: {
          'full_name': fullName?.trim(),
          if (email != null && email.trim().isNotEmpty) 'email': email.trim(),
        },
      );
      return AuthUser.fromJson(
        response.data!['data'] as Map<String, dynamic>,
      );
    });
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    return _guard(() async {
      await _dio.post<Map<String, dynamic>>(
        '/api/v1/users/me/change-password',
        data: {
          'current_password': currentPassword,
          'new_password': newPassword,
        },
      );
    });
  }

  Future<void> logout({String? refreshToken}) async {
    return _guard(() async {
      await _dio.post<Map<String, dynamic>>(
        '/api/v1/auth/logout',
        data: {
          'refresh_token': ?refreshToken,
        },
      );
    });
  }

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on DioException catch (err) {
      if (err.error is ApiException) {
        throw err.error as ApiException;
      }
      throw const ApiException(
        code: 'NETWORK_ERROR',
        message: AppStrings.unexpectedError,
      );
    }
  }
}

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(ref.watch(dioProvider)),
);
