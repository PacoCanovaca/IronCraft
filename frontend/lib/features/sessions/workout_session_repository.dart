import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ironcraft/core/l10n/app_strings.dart';
import 'package:ironcraft/core/network/api_exception.dart';
import 'package:ironcraft/core/network/dio_client.dart';
import 'package:ironcraft/features/sessions/workout_session_models.dart';

class WorkoutSessionRepository {
  WorkoutSessionRepository(this._dio);

  final Dio _dio;

  Future<List<WorkoutSessionModel>> listSessions() async {
    return _guard(() async {
      final response =
          await _dio.get<Map<String, dynamic>>('/api/v1/workout-sessions');
      final data = (response.data?['data'] as List<dynamic>?) ?? const [];
      return data
          .map(
            (item) =>
                WorkoutSessionModel.fromJson(item as Map<String, dynamic>),
          )
          .toList();
    });
  }

  Future<WorkoutSessionModel> createSession({
    String? routineId,
    String? name,
    String sessionMode = 'normal',
    String? clientId,
    String? groupId,
    String? status,
    DateTime? startedAt,
    int? durationSeconds,
    String? notes,
    List<Map<String, dynamic>>? logs,
  }) async {
    return _guard(() async {
      final response = await _dio.post<Map<String, dynamic>>(
        '/api/v1/workout-sessions',
        data: {
          'routine_id': ?routineId,
          if (name != null && name.trim().isNotEmpty) 'name': name.trim(),
          'session_mode': sessionMode,
          'client_id': ?clientId,
          'group_id': ?groupId,
          'status': ?status,
          if (startedAt != null) 'started_at': startedAt.toUtc().toIso8601String(),
          'duration_seconds': ?durationSeconds,
          if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
          'logs': ?logs,
        },
      );
      return WorkoutSessionModel.fromJson(
        response.data!['data'] as Map<String, dynamic>,
      );
    });
  }

  Future<WorkoutSessionModel> getSession(String sessionId) async {
    return _guard(() async {
      final response = await _dio.get<Map<String, dynamic>>(
        '/api/v1/workout-sessions/$sessionId',
      );
      return WorkoutSessionModel.fromJson(
        response.data!['data'] as Map<String, dynamic>,
      );
    });
  }

  Future<WorkoutSessionModel> updateSession(
    String sessionId, {
    String? status,
    int? durationSeconds,
    String? notes,
  }) async {
    return _guard(() async {
      final response = await _dio.patch<Map<String, dynamic>>(
        '/api/v1/workout-sessions/$sessionId',
        data: {
          'status': ?status,
          'duration_seconds': ?durationSeconds,
          'notes': ?notes,
        },
      );
      return WorkoutSessionModel.fromJson(
        response.data!['data'] as Map<String, dynamic>,
      );
    });
  }

  Future<SessionLogModel> addLog(
    String sessionId, {
    String? workoutBlockId,
    required String exerciseId,
    required int orderIndex,
    required int setNumber,
    int? repsCompleted,
    double? weightKg,
    int? restSeconds,
  }) async {
    return _guard(() async {
      final response = await _dio.post<Map<String, dynamic>>(
        '/api/v1/workout-sessions/$sessionId/logs',
        data: {
          'workout_block_id': ?workoutBlockId,
          'exercise_id': exerciseId,
          'order_index': orderIndex,
          'set_number': setNumber,
          'reps_completed': repsCompleted,
          'weight_kg': weightKg,
          'rest_seconds': restSeconds,
          'completed': false,
        },
      );
      return SessionLogModel.fromJson(
        response.data!['data'] as Map<String, dynamic>,
      );
    });
  }

  Future<SessionLogModel> updateLog(
    String sessionId,
    String logId, {
    int? repsCompleted,
    double? weightKg,
    bool? completed,
  }) async {
    return _guard(() async {
      final response = await _dio.patch<Map<String, dynamic>>(
        '/api/v1/workout-sessions/$sessionId/logs/$logId',
        data: {
          'reps_completed': repsCompleted,
          'weight_kg': weightKg,
          'completed': ?completed,
        },
      );
      return SessionLogModel.fromJson(
        response.data!['data'] as Map<String, dynamic>,
      );
    });
  }

  Future<void> deleteLog(String sessionId, String logId) async {
    return _guard(() async {
      await _dio.delete<Map<String, dynamic>>(
        '/api/v1/workout-sessions/$sessionId/logs/$logId',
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

final workoutSessionRepositoryProvider = Provider<WorkoutSessionRepository>(
  (ref) => WorkoutSessionRepository(ref.watch(dioProvider)),
);
