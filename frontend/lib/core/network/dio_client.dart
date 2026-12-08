import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ironcraft/core/config/app_config.dart';
import 'package:ironcraft/core/network/api_exception.dart';
import 'package:ironcraft/core/network/token_storage.dart';

class SessionTokensState {
  const SessionTokensState({
    this.accessToken,
    this.refreshToken,
    this.rememberMe = false,
  });

  final String? accessToken;
  final String? refreshToken;
  final bool rememberMe;
}

class SessionTokensNotifier extends Notifier<SessionTokensState> {
  @override
  SessionTokensState build() => const SessionTokensState();

  void setTokens({
    required String accessToken,
    required String refreshToken,
    required bool rememberMe,
  }) {
    state = SessionTokensState(
      accessToken: accessToken,
      refreshToken: refreshToken,
      rememberMe: rememberMe,
    );
  }

  void clear() {
    state = const SessionTokensState();
  }
}

final sessionTokensProvider =
    NotifierProvider<SessionTokensNotifier, SessionTokensState>(
  SessionTokensNotifier.new,
);

class AuthInterceptor extends Interceptor {
  AuthInterceptor({
    required this.dio,
    required this.readTokens,
    required this.onTokensRefreshed,
    required this.onRefreshFailed,
  });

  final Dio dio;
  final SessionTokensState Function() readTokens;
  final Future<void> Function(String accessToken, String refreshToken)
      onTokensRefreshed;
  final Future<void> Function() onRefreshFailed;

  static const _retryKey = '_auth_retried';

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final token = readTokens().accessToken;
    if (token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final statusCode = err.response?.statusCode;
    final path = err.requestOptions.path;
    final alreadyRetried = err.requestOptions.extra[_retryKey] == true;
    final refreshToken = readTokens().refreshToken;

    final isAuthEndpoint = path.contains('/auth/login') ||
        path.contains('/auth/register') ||
        path.contains('/auth/refresh');

    if (statusCode == 401 &&
        !alreadyRetried &&
        !isAuthEndpoint &&
        refreshToken != null &&
        refreshToken.isNotEmpty) {
      try {
        final refreshClient = Dio(
          BaseOptions(
            baseUrl: dio.options.baseUrl,
            headers: const {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
            },
          ),
        );
        final response = await refreshClient.post<Map<String, dynamic>>(
          '/api/v1/auth/refresh',
          data: {'refresh_token': refreshToken},
        );
        final data = response.data?['data'] as Map<String, dynamic>?;
        final newAccess = data?['access_token'] as String?;
        final newRefresh = data?['refresh_token'] as String?;

        if (newAccess != null && newRefresh != null) {
          await onTokensRefreshed(newAccess, newRefresh);
          final retryOptions = err.requestOptions;
          retryOptions.extra[_retryKey] = true;
          retryOptions.headers['Authorization'] = 'Bearer $newAccess';
          final retried = await dio.fetch<dynamic>(retryOptions);
          return handler.resolve(retried);
        }
      } catch (_) {
        await onRefreshFailed();
      }
    }

    handler.next(err);
  }
}

class ErrorInterceptor extends Interceptor {
  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final apiError = ApiException.fromResponse(
      err.response?.data,
      err.response?.statusCode,
    );
    handler.next(err.copyWith(error: apiError));
  }
}

final dioProvider = Provider<Dio>((ref) {
  final dio = Dio(
    BaseOptions(
      baseUrl: AppConfig.apiBaseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 10),
      headers: const {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
    ),
  );

  dio.interceptors.addAll([
    AuthInterceptor(
      dio: dio,
      readTokens: () => ref.read(sessionTokensProvider),
      onTokensRefreshed: (accessToken, refreshToken) async {
        final rememberMe = ref.read(sessionTokensProvider).rememberMe;
        ref.read(sessionTokensProvider.notifier).setTokens(
              accessToken: accessToken,
              refreshToken: refreshToken,
              rememberMe: rememberMe,
            );
        if (rememberMe) {
          await ref.read(tokenStorageProvider).write(
                StoredSessionTokens(
                  accessToken: accessToken,
                  refreshToken: refreshToken,
                ),
              );
        }
      },
      onRefreshFailed: () async {
        ref.read(sessionTokensProvider.notifier).clear();
        await ref.read(tokenStorageProvider).clear();
      },
    ),
    ErrorInterceptor(),
  ]);

  return dio;
});
