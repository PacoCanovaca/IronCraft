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
import 'package:ironcraft/features/exercises/exercise_catalog_screen.dart';
import 'package:ironcraft/features/exercises/exercise_models.dart';
import 'package:ironcraft/features/exercises/exercise_provider.dart';
import 'package:ironcraft/features/health/health_provider.dart';
import 'package:ironcraft/features/routines/routine_models.dart';
import 'package:ironcraft/features/routines/routine_provider.dart';
import 'package:ironcraft/features/routines/routine_repository.dart';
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
          exercisesProvider.overrideWith((ref) async => sampleExercises),
        ],
        child: const IronCraftApp(),
      ),
    );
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

    // Expand exercise and add a set
    await tester.tap(find.byKey(const Key('block_exercise_header_0_0')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('reps_input_0_0')), findsOneWidget);
    expect(find.byKey(const Key('weight_input_0_0')), findsOneWidget);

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
