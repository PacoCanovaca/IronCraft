import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ironcraft/core/l10n/app_strings.dart';
import 'package:ironcraft/core/network/api_exception.dart';
import 'package:ironcraft/core/network/dio_client.dart';
import 'package:ironcraft/features/dashboard/dashboard_models.dart';

class DashboardRepository {
  DashboardRepository(this._dio);

  final Dio _dio;

  Future<DashboardSummaryModel> getSummary() async {
    try {
      final response =
          await _dio.get<Map<String, dynamic>>('/api/v1/dashboard/summary');
      return DashboardSummaryModel.fromJson(
        response.data!['data'] as Map<String, dynamic>,
      );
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

final dashboardRepositoryProvider = Provider<DashboardRepository>(
  (ref) => DashboardRepository(ref.watch(dioProvider)),
);
