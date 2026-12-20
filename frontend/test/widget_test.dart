import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:ironcraft/core/config/app_config.dart';
import 'package:ironcraft/core/l10n/app_strings.dart';
import 'package:ironcraft/core/l10n/language_provider.dart';
import 'package:ironcraft/core/network/api_exception.dart';
import 'package:ironcraft/core/network/dio_client.dart';
import 'package:ironcraft/core/network/token_storage.dart';
import 'package:ironcraft/features/auth/auth_models.dart';
import 'package:ironcraft/features/auth/auth_provider.dart';
import 'package:ironcraft/features/auth/auth_repository.dart';
import 'package:ironcraft/features/auth/reset_password_screen.dart';
import 'package:ironcraft/features/dashboard/dashboard_models.dart';
import 'package:ironcraft/features/dashboard/dashboard_repository.dart';
import 'package:ironcraft/features/exercises/exercise_catalog_screen.dart';
import 'package:ironcraft/features/exercises/exercise_models.dart';
import 'package:ironcraft/features/exercises/exercise_provider.dart';
import 'package:ironcraft/features/health/health_provider.dart';
import 'package:ironcraft/features/routines/routine_models.dart';
import 'package:ironcraft/features/routines/routine_provider.dart';
import 'package:ironcraft/features/routines/routine_repository.dart';
import 'package:ironcraft/features/sessions/workout_session_models.dart';
import 'package:ironcraft/features/sessions/workout_session_provider.dart';
import 'package:ironcraft/features/sessions/workout_session_repository.dart';
import 'package:ironcraft/features/trainer/trainer_models.dart';
import 'package:ironcraft/features/trainer/trainer_provider.dart';
import 'package:ironcraft/features/trainer/trainer_repository.dart';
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

class _MemoryLanguageStorage implements LanguageStorage {
  String? _code;

  @override
  Future<String?> read() async => _code;

  @override
  Future<void> write(String code) async {
    _code = code;
  }
}

class _FakeAuthRepository implements AuthRepository {
  _FakeAuthRepository(this.user);

  AuthUser user;
  bool logoutCalled = false;
  int passwordChanges = 0;
  String? lastRegisteredRole;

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
    String role = 'user',
  }) async {
    lastRegisteredRole = role;
    user = AuthUser(
      id: user.id,
      email: email,
      fullName: fullName,
      role: role,
      isActive: true,
    );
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

  @override
  Future<AuthUser> updateProfile({
    String? fullName,
    String? email,
  }) async {
    user = AuthUser(
      id: user.id,
      email: (email != null && email.trim().isNotEmpty)
          ? email.trim()
          : user.email,
      fullName: (fullName != null && fullName.trim().isNotEmpty)
          ? fullName.trim()
          : null,
      role: user.role,
      isActive: user.isActive,
    );
    return user;
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    passwordChanges++;
  }

  @override
  Future<void> logout({String? refreshToken}) async {
    logoutCalled = true;
  }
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

  test('catalogCrossAxisCount scales from 2 on mobile up to max 5 on desktop', () {
    expect(catalogCrossAxisCount(360), 2);
    expect(catalogCrossAxisCount(599), 2);
    expect(catalogCrossAxisCount(600), 3);
    expect(catalogCrossAxisCount(900), 4);
    expect(catalogCrossAxisCount(1200), 5);
    expect(catalogCrossAxisCount(1920), 5);
  });

  test('Exercise.thumbnailUrl extracts static first frame from Cloudinary GIF', () {
    const exercise = Exercise(
      id: '1',
      slug: 'barbell-back-squat',
      name: 'Barbell Back Squat',
      muscleGroup: 'quadriceps',
      equipment: 'barbell',
      exerciseType: 'compound',
      animationUrl:
          'https://res.cloudinary.com/axjiogpi/image/upload/v1/ironcraft/exercises/barbell-back-squat.gif',
    );
    expect(
      exercise.thumbnailUrl,
      'https://res.cloudinary.com/axjiogpi/image/upload/pg_1,f_png,w_360/v1/ironcraft/exercises/barbell-back-squat.gif',
    );
  });

  testWidgets('authenticated user lands on catalog grid and opens exercise detail', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final storage = _MemoryTokenStorage();
    await storage.write(
      const StoredSessionTokens(
        accessToken: 'access-123',
        refreshToken: 'refresh-456',
      ),
    );

    const sampleExercises = [
      Exercise(
        id: '1',
        slug: 'barbell-back-squat',
        name: 'Barbell Back Squat',
        description: 'Foundational lower-body compound lift.',
        muscleGroup: 'quadriceps',
        equipment: 'barbell',
        exerciseType: 'compound',
      ),
      Exercise(
        id: '2',
        slug: 'barbell-bicep-curl',
        name: 'Barbell Bicep Curl',
        description: 'Classic elbow-flexion isolation.',
        muscleGroup: 'biceps',
        equipment: 'barbell',
        exerciseType: 'isolation',
      ),
    ];

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          tokenStorageProvider.overrideWithValue(storage),
          authRepositoryProvider
              .overrideWithValue(_FakeAuthRepository(_sampleUser)),
          dashboardRepositoryProvider.overrideWithValue(
            _FakeDashboardRepository(const DashboardSummaryModel()),
          ),
          exercisesProvider.overrideWith((ref) async => sampleExercises),
        ],
        child: const IronCraftApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Authenticated user lands on Home -> tap Exercises in mobile bottom nav
    await tester.tap(find.byKey(const Key('mobile_nav_exercises')));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.catalogTitle), findsOneWidget);
    expect(find.text('Barbell Back Squat'), findsOneWidget);
    expect(find.text('Barbell Bicep Curl'), findsOneWidget);

    // Open Filters dropdown, select Compound + Quadriceps, verify intersection, then Clear filters
    await tester.tap(find.byKey(const Key('filters_menu_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('filter_section_type')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('filter_option_type_compound')));
    await tester.pumpAndSettle();
    expect(find.text('Barbell Back Squat'), findsOneWidget);
    expect(find.text('Barbell Bicep Curl'), findsNothing);

    await tester.tap(find.byKey(const Key('clear_filters_button')));
    await tester.pumpAndSettle();
    expect(find.text('Barbell Bicep Curl'), findsOneWidget);

    // Close filter menu and open Exercise Detail
    await tester.tap(find.byKey(const Key('filters_menu_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('exercise_card_barbell-back-squat')));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.overviewLabel), findsOneWidget);
    expect(find.text('Foundational lower-body compound lift.'), findsOneWidget);
    expect(find.byKey(const Key('back_to_catalog_button')), findsOneWidget);
    // Mobile (<500px) keeps bottom nav fixed and omits Profile from top bar
    expect(find.byKey(const Key('mobile_bottom_nav')), findsOneWidget);
    expect(find.byKey(const Key('navbar_profile_button')), findsNothing);
    expect(find.byKey(const Key('sign_out_button')), findsOneWidget);
  });

  test('filterPanelWidth enforces 340px minimum and 50% maximum when >= 2x min', () {
    expect(filterPanelWidth(360, 328), 328);
    expect(filterPanelWidth(640, 576), 340);
    expect(filterPanelWidth(680, 616), 340);
    expect(filterPanelWidth(1280, 1216), 640);
  });

  testWidgets('responsive nav switches cleanly between desktop (>768) and tablet (500-768)', (
    tester,
  ) async {
    final storage = _MemoryTokenStorage();
    await storage.write(
      const StoredSessionTokens(
        accessToken: 'access-123',
        refreshToken: 'refresh-456',
      ),
    );

    // Desktop (>768)
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          tokenStorageProvider.overrideWithValue(storage),
          authRepositoryProvider
              .overrideWithValue(_FakeAuthRepository(_sampleUser)),
          dashboardRepositoryProvider.overrideWithValue(
            _FakeDashboardRepository(const DashboardSummaryModel()),
          ),
          exercisesProvider.overrideWith((ref) async => const []),
        ],
        child: const IronCraftApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('desktop_nav_links')), findsOneWidget);
    expect(find.byKey(const Key('navbar_profile_button')), findsOneWidget);
    expect(find.byKey(const Key('tablet_menu_button')), findsNothing);
    expect(find.byKey(const Key('mobile_bottom_nav')), findsNothing);

    // Tablet (500-768)
    tester.view.physicalSize = const Size(640, 900);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('desktop_nav_links')), findsNothing);
    expect(find.byKey(const Key('tablet_menu_button')), findsOneWidget);
    expect(find.byKey(const Key('navbar_profile_button')), findsOneWidget);
    expect(find.byKey(const Key('mobile_bottom_nav')), findsNothing);

    await tester.tap(find.byKey(const Key('tablet_menu_button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('tablet_dropdown_menu')), findsOneWidget);
  });

  testWidgets('routines screen shows cards, delete dialog, and expandable detail editor', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final storage = _MemoryTokenStorage();
    await storage.write(
      const StoredSessionTokens(
        accessToken: 'access-123',
        refreshToken: 'refresh-456',
      ),
    );

    const sampleRoutine = RoutineModel(
      id: 'routine-1',
      userId: 'user-1',
      name: 'Upper Power & Conditioning',
      description: 'Heavy push/pull + EMOM',
      blocks: [
        WorkoutBlockModel(
          id: 'block-1',
          orderIndex: 0,
          name: 'Primary Strength',
          groupingType: 'straight_set',
          timingProtocol: 'fixed_rest',
          timingConfig: {'rest_seconds': 90},
          exercises: [
            BlockExerciseModel(
              id: 'bex-1',
              exerciseId: 'ex-1',
              orderIndex: 0,
              sets: 3,
              reps: 8,
              weightKg: 80,
              exercise: RoutineExerciseSummary(
                id: 'ex-1',
                slug: 'barbell-bench-press',
                name: 'Barbell Bench Press',
                muscleGroup: 'chest',
                equipment: 'barbell',
              ),
            ),
          ],
        ),
      ],
    );

    final fakeRoutineRepo = _FakeRoutineRepository(sampleRoutine);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          tokenStorageProvider.overrideWithValue(storage),
          authRepositoryProvider
              .overrideWithValue(_FakeAuthRepository(_sampleUser)),
          dashboardRepositoryProvider.overrideWithValue(
            _FakeDashboardRepository(const DashboardSummaryModel()),
          ),
          exercisesProvider.overrideWith((ref) async => const [
                Exercise(
                  id: 'ex-2',
                  slug: 'pull-up',
                  name: 'Pull-Up',
                  muscleGroup: 'back',
                  equipment: 'pull_up_bar',
                  exerciseType: 'compound',
                ),
              ]),
          routineRepositoryProvider.overrideWithValue(fakeRoutineRepo),
          routinesProvider.overrideWith((ref) async => [sampleRoutine]),
          routineDetailProvider.overrideWith(
            (ref, id) async => fakeRoutineRepo.current,
          ),
        ],
        child: const IronCraftApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Navigate to Routines via NavBar
    await tester.tap(find.byKey(const Key('nav_item_routines')));
    await tester.pumpAndSettle();

    expect(find.text('Upper Power & Conditioning'), findsOneWidget);
    expect(find.text('STRAIGHT SET'), findsOneWidget);
    expect(find.text('FIXED REST'), findsOneWidget);

    // Open delete confirmation dialog and cancel
    await tester.tap(find.byKey(const Key('delete_routine_routine-1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('delete_routine_dialog')), findsOneWidget);
    await tester.tap(find.byKey(const Key('cancel_delete_routine_button')));
    await tester.pumpAndSettle();

    // Open Routine Detail
    await tester.tap(find.byKey(const Key('routine_card_routine-1')));
    await tester.pumpAndSettle();
    expect(find.text('Primary Strength'), findsOneWidget);

    // Edit routine name & description via pencil button
    await tester.tap(find.byKey(const Key('edit_routine_button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('edit_routine_dialog')), findsOneWidget);
    await tester.enterText(
      find.byKey(const Key('edit_routine_name_field')),
      'Upper Power Pro',
    );
    await tester.enterText(
      find.byKey(const Key('edit_routine_description_field')),
      'Updated description',
    );
    await tester.tap(find.byKey(const Key('confirm_edit_routine_button')));
    await tester.pumpAndSettle();
    expect(find.text('Upper Power Pro'), findsOneWidget);
    expect(find.text('Updated description'), findsOneWidget);

    // Edit block name & grouping via pencil button
    await tester.tap(find.byKey(const Key('edit_block_0')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('add_block_dialog')), findsOneWidget);
    await tester.enterText(
      find.byKey(const Key('add_block_name_field')),
      'Main Bench Block',
    );
    await tester.tap(find.byKey(const Key('block_grouping_superset')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm_add_block_button')));
    await tester.pumpAndSettle();
    expect(find.text('Main Bench Block'), findsOneWidget);
    expect(fakeRoutineRepo.current.blocks.first.groupingType, 'superset');

    // Expand exercise, verify independent per-set inputs & range summary
    await tester.tap(find.byKey(const Key('block_exercise_header_0_0')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('reps_input_0_0')), findsOneWidget);
    expect(find.byKey(const Key('weight_input_0_0')), findsOneWidget);
    expect(find.byKey(const Key('reps_input_0_0_1')), findsOneWidget);
    expect(find.byKey(const Key('weight_input_0_0_1')), findsOneWidget);

    await tester.enterText(find.byKey(const Key('reps_input_0_0')), '12');
    await tester.enterText(find.byKey(const Key('weight_input_0_0')), '24');
    await tester.enterText(find.byKey(const Key('reps_input_0_0_1')), '15');
    await tester.enterText(find.byKey(const Key('weight_input_0_0_1')), '28');
    await tester.enterText(find.byKey(const Key('reps_input_0_0_2')), '14');
    await tester.enterText(find.byKey(const Key('weight_input_0_0_2')), '26');
    await tester.tap(find.byKey(const Key('save_exercise_0_0')));
    await tester.pumpAndSettle();
    final savedSetDetails =
        fakeRoutineRepo.current.blocks.first.exercises.first.resolvedSetDetails;
    expect(savedSetDetails[0].reps, 12);
    expect(savedSetDetails[1].reps, 15);
    expect(savedSetDetails[0].weightKg, 24);
    expect(savedSetDetails[1].weightKg, 28);
    expect(find.text('3 × 12-15 · 24-28 kg'), findsOneWidget);

    await tester.tap(find.byKey(const Key('add_set_0_0')));
    await tester.pumpAndSettle();
    expect(fakeRoutineRepo.current.blocks.first.exercises.first.sets, 4);
    // Accordion must stay OPEN after adding a set!
    expect(find.byKey(const Key('reps_input_0_0')), findsOneWidget);

    await tester.tap(find.byKey(const Key('remove_set_0_0')));
    await tester.pumpAndSettle();
    expect(fakeRoutineRepo.current.blocks.first.exercises.first.sets, 3);
    // Accordion must stay OPEN after removing a set!
    expect(find.byKey(const Key('reps_input_0_0')), findsOneWidget);

    // Add a new block via modal
    await tester.tap(find.byKey(const Key('add_block_button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('add_block_dialog')), findsOneWidget);
    await tester.tap(find.byKey(const Key('block_grouping_circuit')));
    await tester.tap(find.byKey(const Key('block_protocol_tabata')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm_add_block_button')));
    await tester.pumpAndSettle();
    expect(fakeRoutineRepo.current.blocks.length, 2);

    // Open Add Exercise modal
    await tester.tap(find.byKey(const Key('add_exercise_block_0')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('add_exercise_dialog')), findsOneWidget);
    await tester.tap(find.byKey(const Key('pick_exercise_pull-up')));
    await tester.pumpAndSettle();
    expect(fakeRoutineRepo.current.blocks.first.exercises.length, 2);

    // Navigate back to Routines and open Create Routine
    await tester.tap(find.byKey(const Key('back_to_routines_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('new_routine_button')));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.createRoutineTitle), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('create_routine_name_field')),
      'Push Day Hypertrophy',
    );
    await tester.tap(find.byKey(const Key('add_block_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm_add_block_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('create_routine_submit_button')));
    await tester.pumpAndSettle();
    expect(fakeRoutineRepo.createdCount, 1);
  });

  testWidgets(
      'active session defers save until finish, triggers rest for fixed_rest and tabata only, warns on uncompleted sets, trims routine, and shows history',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final storage = _MemoryTokenStorage();
    await storage.write(
      const StoredSessionTokens(
        accessToken: 'access',
        refreshToken: 'refresh',
      ),
    );

    const benchSummary = RoutineExerciseSummary(
      id: 'ex-1',
      slug: 'barbell-bench-press',
      name: 'Barbell Bench Press',
      muscleGroup: 'chest',
      equipment: 'barbell',
    );
    const pullupSummary = RoutineExerciseSummary(
      id: 'ex-2',
      slug: 'pull-up',
      name: 'Pull-Up',
      muscleGroup: 'back',
      equipment: 'pull_up_bar',
    );
    const swingSummary = RoutineExerciseSummary(
      id: 'ex-3',
      slug: 'kettlebell-swing',
      name: 'Kettlebell Swing',
      muscleGroup: 'full_body',
      equipment: 'kettlebell',
    );
    const sampleRoutine = RoutineModel(
      id: 'routine-1',
      userId: 'user-1',
      name: 'Upper Power & Tabata',
      blocks: [
        WorkoutBlockModel(
          id: 'block-rest',
          orderIndex: 0,
          name: 'Primary Strength',
          groupingType: 'straight_set',
          timingProtocol: 'fixed_rest',
          timingConfig: {'rest_seconds': 90},
          exercises: [
            BlockExerciseModel(
              id: 'be-1',
              exerciseId: 'ex-1',
              orderIndex: 0,
              sets: 2,
              reps: 8,
              weightKg: 80,
              exercise: benchSummary,
            ),
          ],
        ),
        WorkoutBlockModel(
          id: 'block-emom',
          orderIndex: 1,
          name: 'EMOM Pull',
          groupingType: 'superset',
          timingProtocol: 'emom',
          timingConfig: {'interval_seconds': 60, 'total_minutes': 10},
          exercises: [
            BlockExerciseModel(
              id: 'be-2',
              exerciseId: 'ex-2',
              orderIndex: 0,
              sets: 1,
              reps: 10,
              weightKg: null,
              exercise: pullupSummary,
            ),
          ],
        ),
        WorkoutBlockModel(
          id: 'block-tabata',
          orderIndex: 2,
          name: 'Tabata Finisher',
          groupingType: 'circuit',
          timingProtocol: 'tabata',
          timingConfig: {'work_seconds': 20, 'rest_seconds': 10, 'rounds': 8},
          exercises: [
            BlockExerciseModel(
              id: 'be-3',
              exerciseId: 'ex-3',
              orderIndex: 0,
              sets: 1,
              reps: 15,
              weightKg: 16,
              exercise: swingSummary,
            ),
          ],
        ),
      ],
    );

    final fakeRoutineRepo = _FakeRoutineRepository(sampleRoutine);
    final fakeSessionRepo = _FakeWorkoutSessionRepository();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          tokenStorageProvider.overrideWithValue(storage),
          authRepositoryProvider
              .overrideWithValue(_FakeAuthRepository(_sampleUser)),
          dashboardRepositoryProvider.overrideWithValue(
            _FakeDashboardRepository(const DashboardSummaryModel()),
          ),
          exercisesProvider.overrideWith((ref) async => const []),
          routineRepositoryProvider.overrideWithValue(fakeRoutineRepo),
          routinesProvider.overrideWith((ref) async => [sampleRoutine]),
          routineDetailProvider
              .overrideWith((ref, id) async => fakeRoutineRepo.current),
          workoutSessionRepositoryProvider.overrideWithValue(fakeSessionRepo),
          workoutSessionsProvider
              .overrideWith((ref) async => fakeSessionRepo.sessions),
        ],
        child: const IronCraftApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Go to Routines and tap Start on routine card
    await tester.tap(find.byKey(const Key('nav_item_routines')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('start_routine_routine-1')), findsOneWidget);

    await tester.tap(find.byKey(const Key('start_routine_routine-1')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    // Zero backend calls while starting/editing session!
    expect(fakeSessionRepo.createCalls, 0);
    expect(find.byKey(const Key('global_session_timer')), findsOneWidget);
    expect(find.byKey(const Key('rest_timer_banner')), findsNothing);

    // EMOM set (orderIndex 1, set 1) left UNCHECKED so its entire block gets removed on sync!
    expect(find.byKey(const Key('rest_timer_banner')), findsNothing);

    // Completing Tabata set (orderIndex 2, set 1) DOES start 00:10 rest timer!
    await tester.ensureVisible(find.byKey(const Key('toggle_set_2_1')));
    await tester.tap(find.byKey(const Key('toggle_set_2_1')));
    await tester.pump();
    expect(find.byKey(const Key('rest_timer_banner')), findsOneWidget);
    expect(find.text('00:10'), findsOneWidget);

    // Edit Fixed Rest set 1 (orderIndex 0, set 1) to 10 reps, check it off -> starts 01:30 rest timer & leaves set 2 unchecked
    await tester.ensureVisible(find.byKey(const Key('session_reps_0_1')));
    await tester.pump();
    await tester.enterText(find.byKey(const Key('session_reps_0_1')), '10');
    await tester.ensureVisible(find.byKey(const Key('toggle_set_0_1')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('toggle_set_0_1')));
    await tester.pump();
    expect(find.text('01:30'), findsOneWidget);
    expect(
      tester.widget<TextField>(find.byKey(const Key('session_reps_0_1'))).enabled,
      isFalse,
    );
    expect(fakeSessionRepo.createCalls, 0);

    // Finish workout with 2 unchecked sets -> shows uncompleted_sets_dialog warning!
    await tester.ensureVisible(find.byKey(const Key('finish_workout_button')));
    await tester.tap(find.byKey(const Key('finish_workout_button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('uncompleted_sets_dialog')), findsOneWidget);

    await tester.tap(find.byKey(const Key('confirm_finish_workout_button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('sync_routine_dialog')), findsOneWidget);

    await tester.tap(find.byKey(const Key('update_routine_changes_button')));
    await tester.pumpAndSettle();

    // Persisted once at Finish with ONLY the 2 completed sets
    expect(fakeSessionRepo.createCalls, 1);
    expect(fakeSessionRepo.sessions.length, 1);
    expect(fakeSessionRepo.sessions.first.logs.length, 2);

    // Permanent routine trimmed Bench Press from 2 -> 1 set AND removed the empty EMOM block!
    expect(fakeRoutineRepo.current.blocks.length, 2);
    expect(
      fakeRoutineRepo.current.blocks.any((b) => b.id == 'block-emom'),
      isFalse,
    );
    final benchEx = fakeRoutineRepo.current.blocks.first.exercises.first;
    expect(benchEx.sets, 1);
    expect(benchEx.resolvedSetDetails.first.reps, 10);

    // Lands on read-only Sessions history screen & expands card
    expect(find.text(AppStrings.sessionsTitle), findsOneWidget);
    expect(find.byKey(const Key('sessions_list')), findsOneWidget);
    await tester.tap(find.byKey(Key('session_header_${fakeSessionRepo.sessions.first.id}')));
    await tester.pumpAndSettle();
    expect(find.text('10'), findsOneWidget);
  });

  test('WorkoutBlockModel enforces EMOM and Tabata total sets budget and clamps excess', () {
    const emomBlock = WorkoutBlockModel(
      id: 'b-emom',
      orderIndex: 0,
      groupingType: 'superset',
      timingProtocol: 'emom',
      timingConfig: {'interval_seconds': 60, 'total_minutes': 6},
      exercises: [
        BlockExerciseModel(
          id: 'e1',
          exerciseId: 'ex-1',
          orderIndex: 0,
          sets: 4,
          reps: 8,
        ),
        BlockExerciseModel(
          id: 'e2',
          exerciseId: 'ex-2',
          orderIndex: 1,
          sets: 4,
          reps: 8,
        ),
      ],
    );
    expect(emomBlock.maxTotalSets, 6);
    expect(emomBlock.assignedSets, 8);
    final clamped = emomBlock.clampedToProtocolBudget();
    expect(clamped.assignedSets, 6);
    expect(clamped.exercises[0].sets, 4);
    expect(clamped.exercises[1].sets, 2);

    const tabataBlock = WorkoutBlockModel(
      id: 'b-tabata',
      orderIndex: 0,
      groupingType: 'circuit',
      timingProtocol: 'tabata',
      timingConfig: {'work_seconds': 20, 'rest_seconds': 10, 'rounds': 8},
    );
    expect(tabataBlock.maxTotalSets, 8);
    expect(tabataBlock.remainingSets, 8);
  });

  testWidgets('Home screen renders quick access, top exercises ranking, and recent routines with start CTA',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final storage = _MemoryTokenStorage();
    await storage.write(
      const StoredSessionTokens(
        accessToken: 'access',
        refreshToken: 'refresh',
      ),
    );

    const summary = DashboardSummaryModel(
      topExercises: [
        TopExerciseItem(
          exerciseId: 'ex-1',
          slug: 'barbell-bench-press',
          name: 'Barbell Bench Press',
          muscleGroup: 'chest',
          equipment: 'barbell',
          sessionsCount: 5,
          completedSetsCount: 18,
        ),
        TopExerciseItem(
          exerciseId: 'ex-2',
          slug: 'pull-up',
          name: 'Pull-Up',
          muscleGroup: 'back',
          equipment: 'pull_up_bar',
          sessionsCount: 3,
          completedSetsCount: 9,
        ),
      ],
      recentRoutines: [
        RoutineModel(
          id: 'r-1',
          userId: 'user-1',
          name: 'Upper Power & Conditioning',
          blocks: [],
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          tokenStorageProvider.overrideWithValue(storage),
          authRepositoryProvider
              .overrideWithValue(_FakeAuthRepository(_sampleUser)),
          exercisesProvider.overrideWith((ref) async => const []),
          dashboardRepositoryProvider
              .overrideWithValue(_FakeDashboardRepository(summary)),
          routinesProvider.overrideWith((ref) async => summary.recentRoutines),
          routineDetailProvider
              .overrideWith((ref, id) async => summary.recentRoutines.first),
        ],
        child: const IronCraftApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Lands directly on Home when authenticated!
    expect(find.byKey(const Key('quick_access_exercises')), findsOneWidget);
    expect(find.byKey(const Key('quick_access_routines')), findsOneWidget);
    expect(find.byKey(const Key('quick_access_sessions')), findsOneWidget);
    expect(find.byKey(const Key('home_top_exercises_card')), findsOneWidget);
    expect(find.text('Barbell Bench Press'), findsOneWidget);
    expect(find.text('5 SESSIONS'), findsOneWidget);
    expect(find.text('18 SETS'), findsOneWidget);
    expect(find.byKey(const Key('home_recent_routines_card')), findsOneWidget);
    expect(find.byKey(const Key('home_start_routine_r-1')), findsOneWidget);

    // Quick access navigates to Routines
    await tester.tap(find.byKey(const Key('quick_access_routines')));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.routinesTitle), findsOneWidget);
  });

  testWidgets('Profile screen shows header, updates account details, changes password, and logs out to login',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final storage = _MemoryTokenStorage();
    await storage.write(
      const StoredSessionTokens(
        accessToken: 'access',
        refreshToken: 'refresh-token-xyz-12345',
      ),
    );
    final fakeAuthRepo = _FakeAuthRepository(_sampleUser);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          tokenStorageProvider.overrideWithValue(storage),
          authRepositoryProvider.overrideWithValue(fakeAuthRepo),
          dashboardRepositoryProvider.overrideWithValue(
            _FakeDashboardRepository(const DashboardSummaryModel()),
          ),
          exercisesProvider.overrideWith((ref) async => const []),
        ],
        child: const IronCraftApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Navigate to Profile via top-right profile icon
    await tester.tap(find.byKey(const Key('navbar_profile_button')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('profile_header_card')), findsOneWidget);
    expect(find.text('AR'), findsOneWidget);
    expect(find.text('USER'), findsOneWidget);
    expect(find.text('alex@example.com'), findsNWidgets(2));

    // Update name and save
    await tester.enterText(
      find.byKey(const Key('profile_name_field')),
      'Alex Pro',
    );
    await tester.tap(find.byKey(const Key('profile_save_button')));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.profileUpdatedMessage), findsOneWidget);
    expect(find.text('AP'), findsOneWidget);

    // Change password -> immediately revokes session, clears storage, redirects to /login
    await tester.enterText(
      find.byKey(const Key('profile_current_password_field')),
      'old-pass-123',
    );
    await tester.enterText(
      find.byKey(const Key('profile_new_password_field')),
      'new-pass-456',
    );
    await tester.enterText(
      find.byKey(const Key('profile_confirm_password_field')),
      'new-pass-456',
    );
    await tester.ensureVisible(
      find.byKey(const Key('profile_change_password_button')),
    );
    await tester.tap(find.byKey(const Key('profile_change_password_button')));
    await tester.pumpAndSettle();
    expect(fakeAuthRepo.passwordChanges, 1);
    expect(await storage.read(), isNull);
    expect(find.text(AppStrings.loginTitle), findsOneWidget);
  });

  testWidgets(
      'trainer sees Clients & Groups CRUD, 3-mode workout launcher, TV mode, and trainer session filters',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    const trainerUser = AuthUser(
      id: 'trainer-1',
      email: 'coach@example.com',
      fullName: 'Coach Sam',
      role: 'trainer',
      isActive: true,
    );

    final storage = _MemoryTokenStorage();
    await storage.write(
      const StoredSessionTokens(accessToken: 'access', refreshToken: 'refresh'),
    );

    const sampleRoutine = RoutineModel(
      id: 'r-tv',
      userId: 'trainer-1',
      name: 'Bootcamp HIIT',
      blocks: [
        WorkoutBlockModel(
          id: 'b-tab',
          orderIndex: 0,
          name: 'Tabata Round',
          groupingType: 'circuit',
          timingProtocol: 'tabata',
          timingConfig: {'work_seconds': 20, 'rest_seconds': 10, 'rounds': 2},
          exercises: [
            BlockExerciseModel(
              id: 'be-1',
              exerciseId: 'ex-1',
              orderIndex: 0,
              sets: 2,
              reps: 15,
              exercise: RoutineExerciseSummary(
                id: 'ex-1',
                slug: 'kettlebell-swing',
                name: 'Kettlebell Swing',
                muscleGroup: 'full_body',
                equipment: 'kettlebell',
              ),
            ),
          ],
        ),
      ],
    );

    final fakeTrainerRepo = _FakeTrainerRepository();
    final fakeSessionRepo = _FakeWorkoutSessionRepository();
    final fakeRoutineRepo = _FakeRoutineRepository(sampleRoutine);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          tokenStorageProvider.overrideWithValue(storage),
          authRepositoryProvider
              .overrideWithValue(_FakeAuthRepository(trainerUser)),
          dashboardRepositoryProvider.overrideWithValue(
            _FakeDashboardRepository(
              const DashboardSummaryModel(recentRoutines: [sampleRoutine]),
            ),
          ),
          trainerRepositoryProvider.overrideWithValue(fakeTrainerRepo),
          clientsProvider.overrideWith((ref) async => fakeTrainerRepo.clients),
          clientGroupsProvider
              .overrideWith((ref) async => fakeTrainerRepo.groups),
          routineRepositoryProvider.overrideWithValue(fakeRoutineRepo),
          routinesProvider.overrideWith((ref) async => [sampleRoutine]),
          routineDetailProvider.overrideWith((ref, id) async => sampleRoutine),
          workoutSessionRepositoryProvider.overrideWithValue(fakeSessionRepo),
          workoutSessionsProvider
              .overrideWith((ref) async => fakeSessionRepo.sessions),
        ],
        child: const IronCraftApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Trainer sees Clients link in NavBar
    expect(find.byKey(const Key('nav_item_clients')), findsOneWidget);
    await tester.tap(find.byKey(const Key('nav_item_clients')));
    await tester.pumpAndSettle();

    // Create a Client
    await tester.tap(find.byKey(const Key('new_client_button')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('client_name_field')),
      'Maria Lopez',
    );
    await tester.tap(find.byKey(const Key('save_client_button')));
    await tester.pumpAndSettle();
    expect(fakeTrainerRepo.clients.length, 1);

    // Switch to Groups tab and create a Group
    await tester.tap(find.byKey(const Key('tab_groups')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('new_group_button')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('group_name_field')),
      'Morning Crew',
    );
    await tester.tap(find.byKey(const Key('save_group_button')));
    await tester.pumpAndSettle();
    expect(fakeTrainerRepo.groups.length, 1);

    // Go to Routines and click Start -> 3-mode selector dialog opens
    await tester.tap(find.byKey(const Key('nav_item_routines')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('start_routine_r-tv')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('start_workout_mode_dialog')), findsOneWidget);

    // Select Group Training (TV Mode) & launch
    await tester.tap(find.byKey(const Key('mode_option_group_training')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm_start_mode_button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.byKey(const Key('group_tv_session_screen')), findsOneWidget);
    expect(find.byKey(const Key('tv_giant_timer')), findsOneWidget);
    expect(find.byKey(const Key('tv_current_exercise_name')), findsOneWidget);
    expect(find.text('Kettlebell Swing'), findsOneWidget);

    // Finish TV session -> lands on SessionsScreen with trainer filters
    await tester.tap(find.byKey(const Key('tv_finish_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm_tv_finish_button')));
    await tester.pumpAndSettle();

    expect(fakeSessionRepo.sessions.length, 1);
    expect(fakeSessionRepo.sessions.first.sessionMode, 'group_training');
    expect(find.byKey(const Key('trainer_session_filters')), findsOneWidget);
    expect(find.byKey(const Key('session_filter_groups')), findsOneWidget);
  });

  testWidgets('register screen sends selected trainer role on signup',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final fakeAuthRepo = _FakeAuthRepository(
      const AuthUser(
        id: 'u-new',
        email: 'coach@ironcraft.app',
        fullName: 'Coach Sam',
        role: 'user',
        isActive: true,
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          tokenStorageProvider.overrideWithValue(_MemoryTokenStorage()),
          authRepositoryProvider.overrideWithValue(fakeAuthRepo),
          dashboardRepositoryProvider.overrideWithValue(
            _FakeDashboardRepository(
              const DashboardSummaryModel(topExercises: [], recentRoutines: []),
            ),
          ),
          healthProvider.overrideWith(
            (ref) async => const HealthStatus(
              status: 'ok',
              environment: 'test',
            ),
          ),
        ],
        child: const IronCraftApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('go_to_register_button')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('register_role_user')), findsOneWidget);
    expect(find.byKey(const Key('register_role_trainer')), findsOneWidget);

    await tester.tap(find.byKey(const Key('register_role_trainer')));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('register_name_field')),
      'Coach Sam',
    );
    await tester.enterText(
      find.byKey(const Key('register_email_field')),
      'coach@ironcraft.app',
    );
    await tester.enterText(
      find.byKey(const Key('register_password_field')),
      'strong-pass-123',
    );
    await tester.enterText(
      find.byKey(const Key('register_confirm_password_field')),
      'strong-pass-123',
    );
    await tester.tap(find.byKey(const Key('register_submit_button')));
    await tester.pumpAndSettle();

    expect(fakeAuthRepo.lastRegisteredRole, 'trainer');
    expect(find.byKey(const Key('nav_item_clients')), findsOneWidget);
  });

  testWidgets(
      'switching user after logout refreshes dashboard summary without stale data',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    const userA = AuthUser(
      id: 'user-a',
      email: 'a@ironcraft.app',
      fullName: 'User A',
      role: 'user',
      isActive: true,
    );
    const userB = AuthUser(
      id: 'user-b',
      email: 'b@ironcraft.app',
      fullName: 'User B',
      role: 'user',
      isActive: true,
    );

    final fakeAuthRepo = _FakeAuthRepository(userA);
    final fakeDashboardRepo = _FakeDashboardRepository(
      const DashboardSummaryModel(
        topExercises: [
          TopExerciseItem(
            exerciseId: 'ex-a',
            slug: 'user-a-bench',
            name: 'User A Bench',
            muscleGroup: 'chest',
            equipment: 'barbell',
            sessionsCount: 5,
            completedSetsCount: 15,
          ),
        ],
        recentRoutines: [
          RoutineModel(
            id: 'r-a',
            userId: 'user-a',
            name: 'User A Routine',
            blocks: [],
          ),
        ],
      ),
    );
    final storage = _MemoryTokenStorage();
    await storage.write(
      const StoredSessionTokens(
        accessToken: 'access-a',
        refreshToken: 'refresh-a',
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          tokenStorageProvider.overrideWithValue(storage),
          authRepositoryProvider.overrideWithValue(fakeAuthRepo),
          dashboardRepositoryProvider.overrideWithValue(fakeDashboardRepo),
          healthProvider.overrideWith(
            (ref) async => const HealthStatus(
              status: 'ok',
              environment: 'test',
            ),
          ),
        ],
        child: const IronCraftApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('User A Bench'), findsOneWidget);
    expect(find.text('User A Routine'), findsOneWidget);

    // Log out User A
    await tester.tap(find.byKey(const Key('sign_out_button')));
    await tester.pumpAndSettle();

    // Switch backend data to User B and log in
    fakeAuthRepo.user = userB;
    fakeDashboardRepo.summary = const DashboardSummaryModel(
      topExercises: [
        TopExerciseItem(
          exerciseId: 'ex-b',
          slug: 'user-b-squat',
          name: 'User B Squat',
          muscleGroup: 'legs',
          equipment: 'barbell',
          sessionsCount: 2,
          completedSetsCount: 6,
        ),
      ],
      recentRoutines: [
        RoutineModel(
          id: 'r-b',
          userId: 'user-b',
          name: 'User B Routine',
          blocks: [],
        ),
      ],
    );

    await tester.enterText(
      find.byKey(const Key('login_email_field')),
      'b@ironcraft.app',
    );
    await tester.enterText(
      find.byKey(const Key('login_password_field')),
      'password-123',
    );
    await tester.tap(find.byKey(const Key('login_submit_button')));
    await tester.pumpAndSettle();

    expect(find.text('User A Bench'), findsNothing);
    expect(find.text('User A Routine'), findsNothing);
    expect(find.text('User B Squat'), findsOneWidget);
    expect(find.text('User B Routine'), findsOneWidget);
  });

  testWidgets(
      'PT finish skips routine sync dialog; TV mode hides Next on last set and Cancel discards without saving',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    const trainerUser = AuthUser(
      id: 'trainer-2',
      email: 'coach2@ironcraft.app',
      fullName: 'Coach Two',
      role: 'trainer',
      isActive: true,
    );
    const singleSetRoutine = RoutineModel(
      id: 'r-single',
      userId: 'trainer-2',
      name: 'Single Set Test',
      blocks: [
        WorkoutBlockModel(
          id: 'b-1',
          orderIndex: 0,
          groupingType: 'straight_set',
          timingProtocol: 'fixed_rest',
          timingConfig: {'rest_seconds': 60},
          exercises: [
            BlockExerciseModel(
              id: 'be-1',
              exerciseId: 'ex-1',
              orderIndex: 0,
              sets: 1,
              reps: 10,
              weightKg: 40,
              exercise: RoutineExerciseSummary(
                id: 'ex-1',
                name: 'Goblet Squat',
                slug: 'goblet-squat',
                muscleGroup: 'quads',
                equipment: 'dumbbell',
              ),
            ),
          ],
        ),
      ],
    );

    final fakeAuthRepo = _FakeAuthRepository(trainerUser);
    final fakeRoutineRepo = _FakeRoutineRepository(singleSetRoutine);
    final fakeSessionRepo = _FakeWorkoutSessionRepository();
    final fakeTrainerRepo = _FakeTrainerRepository();
    await fakeTrainerRepo.createClient(name: 'Maya');
    await fakeTrainerRepo.createGroup(name: 'Morning Crew', clientIds: ['c-1']);

    final storage = _MemoryTokenStorage();
    await storage.write(
      const StoredSessionTokens(
        accessToken: 'access-t2',
        refreshToken: 'refresh-t2',
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          tokenStorageProvider.overrideWithValue(storage),
          authRepositoryProvider.overrideWithValue(fakeAuthRepo),
          dashboardRepositoryProvider.overrideWithValue(
            _FakeDashboardRepository(
              const DashboardSummaryModel(
                topExercises: [],
                recentRoutines: [singleSetRoutine],
              ),
            ),
          ),
          routineRepositoryProvider.overrideWithValue(fakeRoutineRepo),
          routinesProvider.overrideWith((ref) async => [singleSetRoutine]),
          workoutSessionRepositoryProvider.overrideWithValue(fakeSessionRepo),
          trainerRepositoryProvider.overrideWithValue(fakeTrainerRepo),
          healthProvider.overrideWith(
            (ref) async => const HealthStatus(
              status: 'ok',
              environment: 'test',
            ),
          ),
        ],
        child: const IronCraftApp(),
      ),
    );
    await tester.pumpAndSettle();

    // 1) Launch Group TV mode on 1-set routine -> Next is hidden, Cancel discards
    await tester.tap(find.byKey(const Key('nav_item_routines')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('start_routine_r-single')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('mode_option_group_training')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm_start_mode_button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.byKey(const Key('group_tv_session_screen')), findsOneWidget);
    expect(find.byKey(const Key('tv_next_button')), findsNothing);
    expect(find.byKey(const Key('tv_cancel_button')), findsOneWidget);

    await tester.tap(find.byKey(const Key('tv_cancel_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('tv_confirm_discard_button')));
    await tester.pumpAndSettle();

    expect(fakeSessionRepo.sessions, isEmpty);

    // 2) Launch Personal Training -> Cancel workout button exists; Finish skips sync_routine_dialog
    await tester.tap(find.byKey(const Key('start_routine_r-single')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('mode_option_personal_training')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm_start_mode_button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.byKey(const Key('pt_client_badge')), findsOneWidget);
    expect(find.byKey(const Key('cancel_workout_button')), findsOneWidget);

    await tester.tap(find.byKey(const Key('finish_workout_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm_finish_workout_button')));
    await tester.pumpAndSettle();

    // Sync routine dialog must NOT appear for personal_training
    expect(find.byKey(const Key('sync_routine_dialog')), findsNothing);
    expect(fakeSessionRepo.sessions.length, 1);
    expect(fakeSessionRepo.sessions.first.sessionMode, 'personal_training');
  });

  testWidgets(
      'language selector switches app to Spanish and persists across sessions',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(() => AppStrings.setLanguage(AppLanguage.en));

    final langStorage = _MemoryLanguageStorage();
    final fakeAuthRepo = _FakeAuthRepository(
      const AuthUser(
        id: 'u-es',
        email: 'es@ironcraft.app',
        fullName: 'Lucia',
        role: 'user',
        isActive: true,
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          tokenStorageProvider.overrideWithValue(_MemoryTokenStorage()),
          languageStorageProvider.overrideWithValue(langStorage),
          authRepositoryProvider.overrideWithValue(fakeAuthRepo),
          dashboardRepositoryProvider.overrideWithValue(
            _FakeDashboardRepository(
              const DashboardSummaryModel(topExercises: [], recentRoutines: []),
            ),
          ),
          healthProvider.overrideWith(
            (ref) async => const HealthStatus(
              status: 'ok',
              environment: 'test',
            ),
          ),
        ],
        child: const IronCraftApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Welcome back'), findsOneWidget);

    // Switch to Spanish via flag selector on Login
    await tester.tap(find.byKey(const Key('language_selector_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('language_option_es')));
    await tester.pumpAndSettle();

    expect(find.text('Bienvenido de nuevo'), findsOneWidget);
    expect(await langStorage.read(), 'es');

    // Navigate to Register -> stays in Spanish
    await tester.tap(find.byKey(const Key('go_to_register_button')));
    await tester.pumpAndSettle();
    expect(find.text('Crea tu cuenta'), findsOneWidget);
    expect(find.text('Cuenta Usuario'), findsOneWidget);
    expect(find.text('Cuenta Entrenador'), findsOneWidget);

    // Simulate new app session with persisted 'es' in storage
    AppStrings.setLanguage(AppLanguage.en);
    final persistedTokens = _MemoryTokenStorage();
    await persistedTokens.write(
      const StoredSessionTokens(accessToken: 'a', refreshToken: 'r'),
    );
    await tester.pumpWidget(
      ProviderScope(
        key: const ValueKey('fresh-session'),
        overrides: [
          tokenStorageProvider.overrideWithValue(persistedTokens),
          languageStorageProvider.overrideWithValue(langStorage),
          authRepositoryProvider.overrideWithValue(fakeAuthRepo),
          dashboardRepositoryProvider.overrideWithValue(
            _FakeDashboardRepository(
              const DashboardSummaryModel(topExercises: [], recentRoutines: []),
            ),
          ),
          healthProvider.overrideWith(
            (ref) async => const HealthStatus(
              status: 'ok',
              environment: 'test',
            ),
          ),
        ],
        child: const IronCraftApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Inicio'), findsOneWidget);
    expect(find.text('Ejercicios'), findsWidgets);
    expect(find.text('Rutinas'), findsWidgets);
    expect(find.text('Sesiones'), findsWidgets);
    expect(
      AppStrings.exerciseName('barbell-back-squat', 'Barbell Back Squat'),
      'Sentadilla con barra',
    );
    expect(AppStrings.groupingType('straight_set'), 'Serie convencional');
  });
}

class _FakeRoutineRepository implements RoutineRepository {
  _FakeRoutineRepository(this.current);

  RoutineModel current;
  int createdCount = 0;

  @override
  Future<List<RoutineModel>> listRoutines() async => [current];

  @override
  Future<RoutineModel> getRoutine(String id) async => current;

  @override
  Future<RoutineModel> createRoutine({
    required String name,
    String? description,
    required List<WorkoutBlockModel> blocks,
  }) async {
    createdCount++;
    return RoutineModel(
      id: 'created-$createdCount',
      userId: 'user-1',
      name: name,
      description: description,
      blocks: blocks,
    );
  }

  @override
  Future<RoutineModel> updateRoutineDetails(
    String id, {
    required String name,
    String? description,
  }) async {
    current = current.copyWith(
      name: name,
      description: description,
      clearDescription: description == null,
    );
    return current;
  }

  @override
  Future<RoutineModel> updateRoutineBlocks(
    String id,
    List<WorkoutBlockModel> blocks,
  ) async {
    current = current.copyWith(blocks: blocks);
    return current;
  }

  @override
  Future<void> deleteRoutine(String id) async {}
}

class _FakeWorkoutSessionRepository implements WorkoutSessionRepository {
  final List<WorkoutSessionModel> sessions = [];
  int createCalls = 0;

  @override
  Future<List<WorkoutSessionModel>> listSessions() async => sessions;

  @override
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
    createCalls++;
    final id = 'sess-$createCalls';
    final parsedLogs = [
      for (var i = 0; i < (logs?.length ?? 0); i++)
        SessionLogModel(
          id: 'log-$i',
          sessionId: id,
          workoutBlockId: logs![i]['workout_block_id'] as String?,
          exerciseId: logs[i]['exercise_id'] as String,
          orderIndex: (logs[i]['order_index'] as int?) ?? 0,
          setNumber: (logs[i]['set_number'] as int?) ?? 1,
          repsCompleted: logs[i]['reps_completed'] as int?,
          weightKg: (logs[i]['weight_kg'] as num?)?.toDouble(),
          restSeconds: logs[i]['rest_seconds'] as int?,
          completed: (logs[i]['completed'] as bool?) ?? true,
        ),
    ];
    final created = WorkoutSessionModel(
      id: id,
      userId: 'user-1',
      routineId: routineId,
      sessionMode: sessionMode,
      clientId: clientId,
      groupId: groupId,
      name: name ?? 'Workout Session',
      status: status ?? 'completed',
      startedAt: startedAt ?? DateTime.now().toUtc(),
      completedAt: DateTime.now().toUtc(),
      durationSeconds: durationSeconds ?? 0,
      notes: notes,
      logs: parsedLogs,
    );
    sessions.insert(0, created);
    return created;
  }

  @override
  Future<WorkoutSessionModel> getSession(String sessionId) async =>
      sessions.first;

  @override
  Future<WorkoutSessionModel> updateSession(
    String sessionId, {
    String? status,
    int? durationSeconds,
    String? notes,
  }) async =>
      sessions.first;

  @override
  Future<SessionLogModel> addLog(
    String sessionId, {
    String? workoutBlockId,
    required String exerciseId,
    required int orderIndex,
    required int setNumber,
    int? repsCompleted,
    double? weightKg,
    int? restSeconds,
  }) async =>
      throw UnimplementedError();

  @override
  Future<SessionLogModel> updateLog(
    String sessionId,
    String logId, {
    int? repsCompleted,
    double? weightKg,
    bool? completed,
  }) async =>
      throw UnimplementedError();

  @override
  Future<void> deleteLog(String sessionId, String logId) async {}
}

class _FakeDashboardRepository implements DashboardRepository {
  _FakeDashboardRepository(this.summary);

  DashboardSummaryModel summary;

  @override
  Future<DashboardSummaryModel> getSummary() async => summary;
}

class _FakeTrainerRepository implements TrainerRepository {
  final List<ClientModel> clients = [];
  final List<ClientGroupModel> groups = [];
  int _seq = 0;

  @override
  Future<List<ClientModel>> listClients() async => List.of(clients);

  @override
  Future<ClientModel> createClient({
    required String name,
    String? email,
    String? notes,
  }) async {
    final c = ClientModel(
      id: 'c-${++_seq}',
      trainerId: 'trainer-1',
      name: name,
      email: email,
      notes: notes,
    );
    clients.add(c);
    return c;
  }

  @override
  Future<ClientModel> updateClient(
    String id, {
    required String name,
    String? email,
    String? notes,
  }) async {
    final idx = clients.indexWhere((c) => c.id == id);
    final updated = ClientModel(
      id: id,
      trainerId: 'trainer-1',
      name: name,
      email: email,
      notes: notes,
    );
    if (idx >= 0) clients[idx] = updated;
    return updated;
  }

  @override
  Future<void> deleteClient(String id) async {
    clients.removeWhere((c) => c.id == id);
  }

  @override
  Future<List<ClientGroupModel>> listGroups() async => List.of(groups);

  @override
  Future<ClientGroupModel> createGroup({
    required String name,
    String? description,
    List<String> clientIds = const [],
  }) async {
    final members = clients.where((c) => clientIds.contains(c.id)).toList();
    final g = ClientGroupModel(
      id: 'g-${++_seq}',
      trainerId: 'trainer-1',
      name: name,
      description: description,
      clients: members,
    );
    groups.add(g);
    return g;
  }

  @override
  Future<ClientGroupModel> updateGroup(
    String id, {
    required String name,
    String? description,
    required List<String> clientIds,
  }) async {
    final members = clients.where((c) => clientIds.contains(c.id)).toList();
    final idx = groups.indexWhere((g) => g.id == id);
    final updated = ClientGroupModel(
      id: id,
      trainerId: 'trainer-1',
      name: name,
      description: description,
      clients: members,
    );
    if (idx >= 0) groups[idx] = updated;
    return updated;
  }

  @override
  Future<void> deleteGroup(String id) async {
    groups.removeWhere((g) => g.id == id);
  }
}
