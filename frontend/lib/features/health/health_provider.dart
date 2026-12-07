import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ironcraft/core/network/dio_client.dart';

class HealthStatus {
  const HealthStatus({required this.status, required this.environment});

  final String status;
  final String environment;
}

final healthProvider = FutureProvider<HealthStatus>((ref) async {
  final dio = ref.watch(dioProvider);
  final response = await dio.get<Map<String, dynamic>>('/api/v1/health');
  final data = (response.data?['data'] as Map<String, dynamic>?) ?? const {};
  return HealthStatus(
    status: (data['status'] as String?) ?? 'unknown',
    environment: (data['environment'] as String?) ?? 'unknown',
  );
});
