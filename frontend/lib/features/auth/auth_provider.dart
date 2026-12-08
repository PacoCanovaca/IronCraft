import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ironcraft/core/l10n/app_strings.dart';
import 'package:ironcraft/core/network/api_exception.dart';
import 'package:ironcraft/core/network/dio_client.dart';
import 'package:ironcraft/core/network/token_storage.dart';
import 'package:ironcraft/features/auth/auth_models.dart';
import 'package:ironcraft/features/auth/auth_repository.dart';

enum AuthStatus { initializing, authenticated, unauthenticated }

class AuthState {
  const AuthState({
    this.status = AuthStatus.initializing,
    this.user,
    this.isSubmitting = false,
    this.errorMessage,
    this.rememberMe = false,
  });

  final AuthStatus status;
  final AuthUser? user;
  final bool isSubmitting;
  final String? errorMessage;
  final bool rememberMe;

  AuthState copyWith({
    AuthStatus? status,
    AuthUser? user,
    bool clearUser = false,
    bool? isSubmitting,
    String? errorMessage,
    bool clearError = false,
    bool? rememberMe,
  }) {
    return AuthState(
      status: status ?? this.status,
      user: clearUser ? null : (user ?? this.user),
      isSubmitting: isSubmitting ?? this.isSubmitting,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      rememberMe: rememberMe ?? this.rememberMe,
    );
  }
}

class AuthNotifier extends Notifier<AuthState> {
  @override
  AuthState build() {
    Future.microtask(restoreSession);
    return const AuthState(status: AuthStatus.initializing);
  }

  Future<void> restoreSession() async {
    final storage = ref.read(tokenStorageProvider);
    final stored = await storage.read();
    if (stored == null) {
      state = const AuthState(status: AuthStatus.unauthenticated);
      return;
    }

    ref.read(sessionTokensProvider.notifier).setTokens(
          accessToken: stored.accessToken,
          refreshToken: stored.refreshToken,
          rememberMe: true,
        );

    try {
      final user = await ref.read(authRepositoryProvider).me();
      state = AuthState(
        status: AuthStatus.authenticated,
        user: user,
        rememberMe: true,
      );
    } catch (_) {
      ref.read(sessionTokensProvider.notifier).clear();
      await storage.clear();
      state = const AuthState(status: AuthStatus.unauthenticated);
    }
  }

  Future<bool> login({
    required String email,
    required String password,
    required bool rememberMe,
  }) async {
    state = state.copyWith(isSubmitting: true, clearError: true);
    try {
      final result = await ref.read(authRepositoryProvider).login(
            email: email,
            password: password,
          );
      await _persistSession(result, rememberMe: rememberMe);
      return true;
    } on ApiException catch (err) {
      state = state.copyWith(isSubmitting: false, errorMessage: err.message);
      return false;
    } catch (_) {
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: AppStrings.unexpectedError,
      );
      return false;
    }
  }

  Future<bool> register({
    required String email,
    required String password,
    String? fullName,
    required bool rememberMe,
  }) async {
    state = state.copyWith(isSubmitting: true, clearError: true);
    try {
      final result = await ref.read(authRepositoryProvider).register(
            email: email,
            password: password,
            fullName: fullName,
          );
      await _persistSession(result, rememberMe: rememberMe);
      return true;
    } on ApiException catch (err) {
      state = state.copyWith(isSubmitting: false, errorMessage: err.message);
      return false;
    } catch (_) {
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: AppStrings.unexpectedError,
      );
      return false;
    }
  }

  Future<void> logout() async {
    ref.read(sessionTokensProvider.notifier).clear();
    await ref.read(tokenStorageProvider).clear();
    state = const AuthState(status: AuthStatus.unauthenticated);
  }

  void clearError() {
    if (state.errorMessage != null) {
      state = state.copyWith(clearError: true);
    }
  }

  Future<void> _persistSession(
    AuthResult result, {
    required bool rememberMe,
  }) async {
    ref.read(sessionTokensProvider.notifier).setTokens(
          accessToken: result.tokens.accessToken,
          refreshToken: result.tokens.refreshToken,
          rememberMe: rememberMe,
        );

    final storage = ref.read(tokenStorageProvider);
    if (rememberMe) {
      await storage.write(
        StoredSessionTokens(
          accessToken: result.tokens.accessToken,
          refreshToken: result.tokens.refreshToken,
        ),
      );
    } else {
      await storage.clear();
    }

    state = AuthState(
      status: AuthStatus.authenticated,
      user: result.user,
      isSubmitting: false,
      rememberMe: rememberMe,
    );
  }
}

final authProvider = NotifierProvider<AuthNotifier, AuthState>(
  AuthNotifier.new,
);
