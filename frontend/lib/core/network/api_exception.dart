import 'package:ironcraft/core/l10n/app_strings.dart';

class ApiException implements Exception {
  const ApiException({
    required this.code,
    required this.message,
    this.statusCode,
    this.details = const [],
  });

  final String code;
  final String message;
  final int? statusCode;
  final List<dynamic> details;

  factory ApiException.fromResponse(dynamic data, int? statusCode) {
    if (data is Map<String, dynamic> && data['error'] is Map<String, dynamic>) {
      final error = data['error'] as Map<String, dynamic>;
      return ApiException(
        code: (error['code'] as String?) ?? 'UNKNOWN_ERROR',
        message: (error['message'] as String?) ?? AppStrings.unexpectedError,
        statusCode: statusCode,
        details: (error['details'] as List<dynamic>?) ?? const [],
      );
    }

    return ApiException(
      code: 'HTTP_${statusCode ?? 'ERROR'}',
      message: AppStrings.unexpectedError,
      statusCode: statusCode,
    );
  }

  @override
  String toString() => 'ApiException($code, status=$statusCode): $message';
}
