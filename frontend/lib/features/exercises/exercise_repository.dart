import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ironcraft/core/l10n/app_strings.dart';
import 'package:ironcraft/core/network/api_exception.dart';
import 'package:ironcraft/core/network/dio_client.dart';
import 'package:ironcraft/features/exercises/exercise_models.dart';

class ExerciseRepository {
  ExerciseRepository(this._dio);

  final Dio _dio;

  Future<List<Exercise>> listExercises({
    String? muscleGroup,
    String? equipment,
    String? exerciseType,
    String? search,
  }) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/api/v1/exercises',
        queryParameters: {
          'muscle_group': ?muscleGroup,
          'equipment': ?equipment,
          'exercise_type': ?exerciseType,
          if (search != null && search.trim().isNotEmpty)
            'search': search.trim(),
        },
      );
      final data = (response.data?['data'] as List<dynamic>?) ?? const [];
      return data
          .map((item) => Exercise.fromJson(item as Map<String, dynamic>))
          .toList();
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

final exerciseRepositoryProvider = Provider<ExerciseRepository>(
  (ref) => ExerciseRepository(ref.watch(dioProvider)),
);
