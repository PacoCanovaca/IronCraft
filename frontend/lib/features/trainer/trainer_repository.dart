import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ironcraft/core/l10n/app_strings.dart';
import 'package:ironcraft/core/network/api_exception.dart';
import 'package:ironcraft/core/network/dio_client.dart';
import 'package:ironcraft/features/trainer/trainer_models.dart';

class TrainerRepository {
  TrainerRepository(this._dio);

  final Dio _dio;

  Future<List<ClientModel>> listClients() async {
    return _guard(() async {
      final response = await _dio.get<Map<String, dynamic>>('/api/v1/clients');
      final data = (response.data?['data'] as List<dynamic>?) ?? const [];
      return data
          .map((item) => ClientModel.fromJson(item as Map<String, dynamic>))
          .toList();
    });
  }

  Future<ClientModel> createClient({
    required String name,
    String? email,
    String? notes,
  }) async {
    return _guard(() async {
      final trimmedEmail = email?.trim();
      final trimmedNotes = notes?.trim();
      final response = await _dio.post<Map<String, dynamic>>(
        '/api/v1/clients',
        data: {
          'name': name.trim(),
          if (trimmedEmail != null && trimmedEmail.isNotEmpty)
            'email': trimmedEmail,
          if (trimmedNotes != null && trimmedNotes.isNotEmpty)
            'notes': trimmedNotes,
        },
      );
      return ClientModel.fromJson(
        response.data!['data'] as Map<String, dynamic>,
      );
    });
  }

  Future<ClientModel> updateClient(
    String id, {
    required String name,
    String? email,
    String? notes,
  }) async {
    return _guard(() async {
      final trimmedEmail = email?.trim();
      final trimmedNotes = notes?.trim();
      final response = await _dio.patch<Map<String, dynamic>>(
        '/api/v1/clients/$id',
        data: {
          'name': name.trim(),
          'email': (trimmedEmail == null || trimmedEmail.isEmpty)
              ? null
              : trimmedEmail,
          'notes': (trimmedNotes == null || trimmedNotes.isEmpty)
              ? null
              : trimmedNotes,
        },
      );
      return ClientModel.fromJson(
        response.data!['data'] as Map<String, dynamic>,
      );
    });
  }

  Future<void> deleteClient(String id) async {
    return _guard(() async {
      await _dio.delete<Map<String, dynamic>>('/api/v1/clients/$id');
    });
  }

  Future<List<ClientGroupModel>> listGroups() async {
    return _guard(() async {
      final response =
          await _dio.get<Map<String, dynamic>>('/api/v1/client-groups');
      final data = (response.data?['data'] as List<dynamic>?) ?? const [];
      return data
          .map(
            (item) => ClientGroupModel.fromJson(item as Map<String, dynamic>),
          )
          .toList();
    });
  }

  Future<ClientGroupModel> createGroup({
    required String name,
    String? description,
    List<String> clientIds = const [],
  }) async {
    return _guard(() async {
      final trimmedDesc = description?.trim();
      final response = await _dio.post<Map<String, dynamic>>(
        '/api/v1/client-groups',
        data: {
          'name': name.trim(),
          if (trimmedDesc != null && trimmedDesc.isNotEmpty)
            'description': trimmedDesc,
          'client_ids': clientIds,
        },
      );
      return ClientGroupModel.fromJson(
        response.data!['data'] as Map<String, dynamic>,
      );
    });
  }

  Future<ClientGroupModel> updateGroup(
    String id, {
    required String name,
    String? description,
    required List<String> clientIds,
  }) async {
    return _guard(() async {
      final trimmedDesc = description?.trim();
      final response = await _dio.patch<Map<String, dynamic>>(
        '/api/v1/client-groups/$id',
        data: {
          'name': name.trim(),
          'description': (trimmedDesc == null || trimmedDesc.isEmpty)
              ? null
              : trimmedDesc,
          'client_ids': clientIds,
        },
      );
      return ClientGroupModel.fromJson(
        response.data!['data'] as Map<String, dynamic>,
      );
    });
  }

  Future<void> deleteGroup(String id) async {
    return _guard(() async {
      await _dio.delete<Map<String, dynamic>>('/api/v1/client-groups/$id');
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

final trainerRepositoryProvider = Provider<TrainerRepository>(
  (ref) => TrainerRepository(ref.watch(dioProvider)),
);
