import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:ironcraft/core/config/app_config.dart';
import 'package:ironcraft/core/l10n/app_strings.dart';
import 'package:ironcraft/core/network/api_exception.dart';
import 'package:ironcraft/core/network/dio_client.dart';
import 'package:ironcraft/core/network/token_storage.dart';
import 'package:ironcraft/features/auth/auth_models.dart';
import 'package:ironcraft/features/auth/auth_provider.dart';
import 'package:ironcraft/features/auth/auth_repository.dart';
import 'package:ironcraft/features/auth/reset_password_screen.dart';
import 'package:ironcraft/features/health/health_provider.dart';
import 'package:ironcraft/main.dart';
import 'package:material_ui/material_ui.dart';

class _MemoryTokenStorage implements TokenStorage {
  StoredSessionTokens? _tokens;

  @override
  Future<StoredSessionTokens?> read() async => _tokens;

  @override
  Future<void> write(StoredSessionTokens tokens) async {
    _tokens = tokens;
  }

  @override
  Future<void> clear() async {
    _tokens = null;
  }
}

class _FakeAuthRepository implements AuthRepository {
  _FakeAuthRepository(this.user);

  final AuthUser user;

  @override
  Future<AuthResult> login({
    required String email,
    required String password,
  }) async {
    return AuthResult(
      user: user,
      tokens: const TokenPair(
        accessToken: 'access-123',
        refreshToken: 'refresh-456',
        expiresIn: 1800,
      ),
    );
  }

  @override
  Future<AuthResult> register({
    required String email,
    required String password,
    String? fullName,
  }) async {
    return AuthResult(
      user: user,
      tokens: const TokenPair(
        accessToken: 'access-123',
        refreshToken: 'refresh-456',
        expiresIn: 1800,
      ),
    );
  }

  @override
  Future<AuthUser> me() async => user;

  @override
  Future<String?> requestPasswordReset({required String email}) async {
    return 'http://localhost:8080/#/reset-password?token=fake-token-1234567890';
  }

  @override
  Future<void> resetPassword({
    required String token,
    required String newPassword,
  }) async {}
}

const _sampleUser = AuthUser(
  id: '01950000-0000-7000-8000-000000000001',
  email: 'alex@example.com',
  fullName: 'Alex Rivera',
  role: 'user',
  isActive: true,
);

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('unauthenticated user lands on responsive login & can navigate to register', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final storage = _MemoryTokenStorage();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          tokenStorageProvider.overrideWithValue(storage),
          authRepositoryProvider.overrideWithValue(_FakeAuthRepository(_sampleUser)),
          healthProvider.overrideWith(
            (ref) async => const HealthStatus(
              status: 'ok',
              environment: 'development',
            ),
          ),
        ],
        child: const IronCraftApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.loginTitle), findsOneWidget);
    expect(find.byKey(const Key('login_remember_me')), findsOneWidget);

    await tester.tap(find.byKey(const Key('go_to_register_button')));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.registerTitle), findsOneWidget);
    expect(find.byKey(const Key('register_remember_me')), findsOneWidget);
  });

  testWidgets('desktop viewport renders split hero panel and validates login form', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final storage = _MemoryTokenStorage();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          tokenStorageProvider.overrideWithValue(storage),
          authRepositoryProvider.overrideWithValue(_FakeAuthRepository(_sampleUser)),
          healthProvider.overrideWith(
            (ref) async => const HealthStatus(
              status: 'ok',
              environment: 'development',
            ),
          ),
        ],
        child: const IronCraftApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.heroHeadline), findsOneWidget);

    await tester.tap(find.byKey(const Key('login_submit_button')));
    await tester.pump();
    expect(find.text(AppStrings.emailRequired), findsOneWidget);
    expect(find.text(AppStrings.passwordRequired), findsOneWidget);
  });

  test('AuthNotifier persists tokens only when rememberMe is true and restores session', () async {
    final storage = _MemoryTokenStorage();
    final container = ProviderContainer(
      overrides: [
        tokenStorageProvider.overrideWithValue(storage),
        authRepositoryProvider.overrideWithValue(_FakeAuthRepository(_sampleUser)),
      ],
    );
    addTearDown(container.dispose);

    // Login with rememberMe = true -> saves tokens
    final ok = await container.read(authProvider.notifier).login(
          email: _sampleUser.email,
          password: 'password123',
          rememberMe: true,
        );
    expect(ok, isTrue);
    expect(container.read(authProvider).status, AuthStatus.authenticated);
    expect((await storage.read())?.refreshToken, 'refresh-456');

    // Fresh container simulates reopening the app -> auto-restores session
    final reopened = ProviderContainer(
      overrides: [
        tokenStorageProvider.overrideWithValue(storage),
        authRepositoryProvider.overrideWithValue(_FakeAuthRepository(_sampleUser)),
      ],
    );
    addTearDown(reopened.dispose);
    await reopened.read(authProvider.notifier).restoreSession();
    expect(reopened.read(authProvider).status, AuthStatus.authenticated);
    expect(reopened.read(authProvider).user?.email, _sampleUser.email);

    // Login with rememberMe = false -> clears persisted storage
    await reopened.read(authProvider.notifier).login(
          email: _sampleUser.email,
          password: 'password123',
          rememberMe: false,
        );
    expect(await storage.read(), isNull);
  });

  test('dioProvider defaults to localhost:8000', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final dio = container.read(dioProvider);
    expect(dio.options.baseUrl, AppConfig.apiBaseUrl);
    expect(dio.options.baseUrl, 'http://localhost:8000');
  });

  test('ApiException parses FastAPI error envelope', () {
    final exception = ApiException.fromResponse(
      {
        'error': {
          'code': 'NOT_FOUND',
          'message': 'Routine not found',
          'details': [],
        },
      },
      404,
    );

    expect(exception.code, 'NOT_FOUND');
    expect(exception.message, 'Routine not found');
    expect(exception.statusCode, 404);
  });

  testWidgets('forgot password flow navigates from login and confirms email sent', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final storage = _MemoryTokenStorage();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          tokenStorageProvider.overrideWithValue(storage),
          authRepositoryProvider.overrideWithValue(_FakeAuthRepository(_sampleUser)),
        ],
        child: const IronCraftApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('forgot_password_link')));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.forgotPasswordTitle), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('forgot_email_field')),
      'alex@example.com',
    );
    await tester.tap(find.byKey(const Key('forgot_submit_button')));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.checkEmailTitle), findsOneWidget);
  });

  testWidgets('reset password screen handles missing token and validates matching passwords', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(_FakeAuthRepository(_sampleUser)),
        ],
        child: const MaterialApp(home: ResetPasswordScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.invalidResetLinkError), findsOneWidget);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(_FakeAuthRepository(_sampleUser)),
        ],
        child: const MaterialApp(
          home: ResetPasswordScreen(token: 'valid-token-1234567890'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('reset_new_password_field')),
      'StrongPass123!',
    );
    await tester.enterText(
      find.byKey(const Key('reset_confirm_password_field')),
      'DifferentPass!',
    );
    await tester.tap(find.byKey(const Key('reset_submit_button')));
    await tester.pump();
    expect(find.text(AppStrings.passwordMismatch), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('reset_confirm_password_field')),
      'StrongPass123!',
    );
    await tester.tap(find.byKey(const Key('reset_submit_button')));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.passwordUpdatedTitle), findsWidgets);
  });
}
