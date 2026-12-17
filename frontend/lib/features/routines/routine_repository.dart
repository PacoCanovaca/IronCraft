import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ironcraft/core/l10n/app_strings.dart';
import 'package:ironcraft/core/network/api_exception.dart';
import 'package:ironcraft/core/network/dio_client.dart';
import 'package:ironcraft/features/routines/routine_models.dart';

class RoutineRepository {
  RoutineRepository(this._dio);

  final Dio _dio;

  Future<List<RoutineModel>> listRoutines() async {
    return _guard(() async {
      final response = await _dio.get<Map<String, dynamic>>('/api/v1/routines');
      final data = (response.data?['data'] as List<dynamic>?) ?? const [];
      return data
          .map((item) => RoutineModel.fromJson(item as Map<String, dynamic>))
          .toList();
    });
  }

  Future<RoutineModel> getRoutine(String id) async {
    return _guard(() async {
      final response =
          await _dio.get<Map<String, dynamic>>('/api/v1/routines/$id');
      return RoutineModel.fromJson(
        response.data!['data'] as Map<String, dynamic>,
      );
    });
  }

  Future<RoutineModel> createRoutine({
    required String name,
    String? description,
    required List<WorkoutBlockModel> blocks,
  }) async {
    return _guard(() async {
      final response = await _dio.post<Map<String, dynamic>>(
        '/api/v1/routines',
        data: {
          'name': name.trim(),
          if (description != null && description.trim().isNotEmpty)
            'description': description.trim(),
          'blocks': [
            for (var i = 0; i < blocks.length; i++) blocks[i].toInputJson(i),
          ],
        },
      );
      return RoutineModel.fromJson(
        response.data!['data'] as Map<String, dynamic>,
      );
    });
  }

  Future<RoutineModel> updateRoutineDetails(
    String id, {
    required String name,
    String? description,
  }) async {
    return _guard(() async {
      final trimmedDesc = description?.trim();
      final response = await _dio.patch<Map<String, dynamic>>(
        '/api/v1/routines/$id',
        data: {
          'name': name.trim(),
          'description':
              (trimmedDesc == null || trimmedDesc.isEmpty) ? null : trimmedDesc,
        },
      );
      return RoutineModel.fromJson(
        response.data!['data'] as Map<String, dynamic>,
      );
    });
  }

  Future<RoutineModel> updateRoutineBlocks(
    String id,
    List<WorkoutBlockModel> blocks,
  ) async {
    return _guard(() async {
      final response = await _dio.patch<Map<String, dynamic>>(
        '/api/v1/routines/$id',
        data: {
          'blocks': [
            for (var i = 0; i < blocks.length; i++) blocks[i].toInputJson(i),
          ],
        },
      );
      return RoutineModel.fromJson(
        response.data!['data'] as Map<String, dynamic>,
      );
    });
  }

  Future<void> deleteRoutine(String id) async {
    return _guard(() async {
      await _dio.delete<Map<String, dynamic>>('/api/v1/routines/$id');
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

final routineRepositoryProvider = Provider<RoutineRepository>(
  (ref) => RoutineRepository(ref.watch(dioProvider)),
);
