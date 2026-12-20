import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ironcraft/features/auth/auth_provider.dart';
import 'package:ironcraft/features/sessions/workout_session_models.dart';
import 'package:ironcraft/features/sessions/workout_session_repository.dart';

final workoutSessionsProvider =
    FutureProvider.autoDispose<List<WorkoutSessionModel>>((ref) async {
  final userId = ref.watch(authProvider.select((s) => s.user?.id));
  if (userId == null) return const [];
  return ref.watch(workoutSessionRepositoryProvider).listSessions();
});

final workoutSessionProvider =
    FutureProvider.autoDispose.family<WorkoutSessionModel, String>(
  (ref, sessionId) {
    ref.watch(authProvider.select((s) => s.user?.id));
    return ref.watch(workoutSessionRepositoryProvider).getSession(sessionId);
  },
);
