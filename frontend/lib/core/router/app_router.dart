import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:ironcraft/core/l10n/app_strings.dart';
import 'package:ironcraft/core/theme/app_tokens.dart';
import 'package:ironcraft/features/auth/auth_provider.dart';
import 'package:ironcraft/features/auth/forgot_password_screen.dart';
import 'package:ironcraft/features/auth/login_screen.dart';
import 'package:ironcraft/features/auth/register_screen.dart';
import 'package:ironcraft/features/auth/reset_password_screen.dart';
import 'package:ironcraft/features/dashboard/home_screen.dart';
import 'package:ironcraft/features/exercises/exercise_catalog_screen.dart';
import 'package:ironcraft/features/exercises/exercise_detail_screen.dart';
import 'package:ironcraft/features/exercises/exercise_models.dart';
import 'package:ironcraft/features/profile/profile_screen.dart';
import 'package:ironcraft/features/routines/create_routine_screen.dart';
import 'package:ironcraft/features/routines/routine_detail_screen.dart';
import 'package:ironcraft/features/routines/routine_models.dart';
import 'package:ironcraft/features/routines/routines_screen.dart';
import 'package:ironcraft/features/sessions/active_session_screen.dart';
import 'package:ironcraft/features/sessions/group_tv_session_screen.dart';
import 'package:ironcraft/features/sessions/sessions_screen.dart';
import 'package:ironcraft/features/sessions/start_workout_launcher.dart';
import 'package:ironcraft/features/trainer/clients_groups_screen.dart';
import 'package:ironcraft/features/trainer/trainer_models.dart';
import 'package:material_ui/material_ui.dart';

class _RouterRefreshNotifier extends ChangeNotifier {
  void refresh() => notifyListeners();
}

final routerProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = _RouterRefreshNotifier();
  ref.listen<AuthState>(authProvider, (prev, next) {
    if (prev?.status != next.status) {
      refreshNotifier.refresh();
    }
  });
  ref.onDispose(refreshNotifier.dispose);

  final router = GoRouter(
    initialLocation: '/',
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      final status = ref.read(authProvider).status;
      final location = state.matchedLocation;
      final isRecoveryRoute =
          location == '/forgot-password' || location == '/reset-password';
      if (isRecoveryRoute) return null;

      final isAuthRoute = location == '/login' || location == '/register';

      if (status == AuthStatus.initializing) {
        return location == '/splash' ? null : '/splash';
      }

      if (status == AuthStatus.unauthenticated) {
        return isAuthRoute ? null : '/login';
      }

      if (isAuthRoute || location == '/splash') {
        return '/';
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/splash',
        name: 'splash',
        builder: (context, state) => const _SessionSplashScreen(),
      ),
      GoRoute(
        path: '/login',
        name: 'login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/register',
        name: 'register',
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: '/forgot-password',
        name: 'forgot-password',
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: '/reset-password',
        name: 'reset-password',
        builder: (context, state) => ResetPasswordScreen(
          token: state.uri.queryParameters['token'],
        ),
      ),
      GoRoute(
        path: '/',
        name: 'home',
        builder: (context, state) => const HomeScreen(),
      ),
      GoRoute(
        path: '/home',
        redirect: (context, state) => '/',
      ),
      GoRoute(
        path: '/exercises',
        name: 'catalog',
        builder: (context, state) => const ExerciseCatalogScreen(),
      ),
      GoRoute(
        path: '/exercises/:slug',
        name: 'exercise-detail',
        builder: (context, state) => ExerciseDetailScreen(
          slug: state.pathParameters['slug']!,
          initialExercise: state.extra is Exercise
              ? state.extra as Exercise
              : null,
        ),
      ),
      GoRoute(
        path: '/routines',
        name: 'routines',
        builder: (context, state) => const RoutinesScreen(),
      ),
      GoRoute(
        path: '/routines/new',
        name: 'routine-create',
        builder: (context, state) => const CreateRoutineScreen(),
      ),
      GoRoute(
        path: '/routines/:id',
        name: 'routine-detail',
        builder: (context, state) => RoutineDetailScreen(
          routineId: state.pathParameters['id']!,
          initialRoutine: state.extra is RoutineModel
              ? state.extra as RoutineModel
              : null,
        ),
      ),
      GoRoute(
        path: '/sessions',
        name: 'sessions',
        builder: (context, state) => const SessionsScreen(),
      ),
      GoRoute(
        path: '/profile',
        name: 'profile',
        builder: (context, state) => const ProfileScreen(),
      ),
      GoRoute(
        path: '/sessions/active/:routineId',
        name: 'active-session',
        builder: (context, state) {
          final extra = state.extra;
          if (extra is ActiveSessionLaunchArgs) {
            return ActiveSessionScreen(
              routineId: state.pathParameters['routineId']!,
              initialRoutine: extra.routine,
              sessionMode: extra.sessionMode,
              clientId: extra.clientId,
              clientName: extra.clientName,
            );
          }
          return ActiveSessionScreen(
            routineId: state.pathParameters['routineId']!,
            initialRoutine: extra is RoutineModel ? extra : null,
          );
        },
      ),
      GoRoute(
        path: '/sessions/tv/:routineId',
        name: 'group-tv-session',
        builder: (context, state) {
          final extra = state.extra;
          final args = extra is ActiveSessionLaunchArgs ? extra : null;
          return GroupTvSessionScreen(
            routineId: state.pathParameters['routineId']!,
            groupId: args?.groupId ?? '',
            groupName: args?.groupName,
            initialRoutine: args?.routine,
          );
        },
      ),
      GoRoute(
        path: '/clients',
        name: 'clients',
        builder: (context, state) => const ClientsGroupsScreen(),
      ),
      GoRoute(
        path: '/clients/:id',
        name: 'client-detail',
        builder: (context, state) => ClientOrGroupDetailScreen(
          isGroup: false,
          entityId: state.pathParameters['id']!,
          initialClient: state.extra is ClientModel
              ? state.extra as ClientModel
              : null,
        ),
      ),
      GoRoute(
        path: '/client-groups/:id',
        name: 'client-group-detail',
        builder: (context, state) => ClientOrGroupDetailScreen(
          isGroup: true,
          entityId: state.pathParameters['id']!,
          initialGroup: state.extra is ClientGroupModel
              ? state.extra as ClientGroupModel
              : null,
        ),
      ),
    ],
  );

  ref.onDispose(router.dispose);
  return router;
});

class _SessionSplashScreen extends StatelessWidget {
  const _SessionSplashScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(color: AppColors.brand),
            const SizedBox(height: AppSpacing.md),
            Text(
              AppStrings.restoringSession,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }
}
